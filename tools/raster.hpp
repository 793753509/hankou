// Offline orthographic sprite renderer. Model distances are in metres.
// Colour is evaluated before reducing the samples to a limited pixel grid.
#pragma once
#include <algorithm>
#include <array>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <vector>
#include <random>
using namespace std;
constexpr double PI=3.141592653589793, TAU=2*PI;
struct V{
    double x=0,y=0,z=0;
    V operator+(V b)const{return {x+b.x,y+b.y,z+b.z};}
    V operator-(V b)const{return {x-b.x,y-b.y,z-b.z};}
    V operator*(double s)const{return {x*s,y*s,z*s};}
    double dot(V b)const{return x*b.x+y*b.y+z*b.z;}
    V cross(V b)const{return {y*b.z-z*b.y,z*b.x-x*b.z,x*b.y-y*b.x};}
    V unit()const{return *this*(1/sqrt(max(1e-12,dot(*this))));}
};
V mix(V a,V b,double t){return a*(1-t)+b*t;}
V rgb(int c){return {double((c>>16)&255),double((c>>8)&255),double(c&255)};}
struct M{
    V c;
    double metal,lit;
    M(int color,double shine=0,double emission=0):c(rgb(color)),metal(shine),lit(emission){}
};
struct Raster{
    // Same 24 x 12 ground projection as paint.py. Subsamples exist only
    // while resolving coverage, never in the runtime textures.
    static constexpr int SS=4;
    int w,h;
    double ca,sa,scale;
    V org,pivot;
    vector<float> depth;
    vector<V> paint;
    Raster(int width,int height,V anchor,double ang=0,double s=1,V o={}):
        w(width*SS),h(height*SS),ca(cos(ang)),sa(sin(ang)),scale(s),org(o),pivot(anchor),
        depth(w*h,-1000),paint(w*h){}
    double pitch=0;
    V rotate(V a)const{
        if(pitch!=0)a={a.x*cos(pitch)+a.z*sin(pitch),a.y,a.z*cos(pitch)-a.x*sin(pitch)};
        return {a.x*ca-a.y*sa,a.x*sa+a.y*ca,a.z};}
    V project(V a)const{
        if(pitch!=0)a.z-=.86;
        a=rotate(a)*scale+org;
        if(pitch!=0){
            a.z+=scale*(.86*cos(pitch)-.24*sin(pitch));
            a.z=max(.025,a.z);
        }
        return {(pivot.x+24*(a.x-a.y))*SS,(pivot.y+12*(a.x+a.y)-29.394*a.z)*SS,
            (a.x+a.y)*.612372+a.z*.5};
    }
    V shade(M m,V n){
        n=rotate(n).unit();
        const V eye={.612372,.612372,.5};
        if(n.dot(eye)<0)n=n*(-1);
        V key={-.32,.67,.67},back={.29,-.86,.42};
        double direct=max(0.,n.dot(key)),sky=max(0.,n.z);
        double rim=max(0.,n.dot(back)),edge=pow(1-max(0.,n.dot(eye)),3);
        double b=.44+.63*direct+.16*sky+.19*rim;
        double spec=pow(max(0.,n.dot((eye+key).unit())),20)*m.metal;
        double glint=pow(max(0.,n.dot((eye+back).unit())),16)*m.metal;
        V result=m.c*b+V{10,17,28}*(1-direct)*.55+V{28,7,-13}*direct*direct
          +V{55,96,117}*(edge*.6+rim*.38)+V{117,98,81}*spec+V{98,140,169}*glint;
        return mix(result,m.c,m.lit);
    }
    void tri(V a,V b,V c,V color){
        int l=max(0,int(min({a.x,b.x,c.x}))),r=min(w-1,int(max({a.x,b.x,c.x})));
        int t=max(0,int(min({a.y,b.y,c.y}))),d=min(h-1,int(max({a.y,b.y,c.y})));
        V u=b-a,v=c-a;
        double det=u.x*v.y-v.x*u.y;
        if(abs(det)<1e-7)return;
        for(int y=t;y<=d;y++)for(int x=l;x<=r;x++){
            double dx=x+.5-a.x,dy=y+.5-a.y;
            double p=(dx*v.y-dy*v.x)/det,q=(dy*u.x-dx*u.y)/det;
            if(p<-.000001||q<-.000001||p+q>1.000001)continue;
            double z=a.z+u.z*p+v.z*q;
            int at=y*w+x;
            if(z>=depth[at]-1e-6){depth[at]=z;paint[at]=color;}
        }
    }
    void face(V a,V b,V c,V d,M m){
        V n=(b-a).cross(d-a);
        if(n.dot(n)<1e-12)n=(b-a).cross(c-a);
        V col=shade(m,n);
        a=project(a);b=project(b);c=project(c);d=project(d);
        tri(a,b,c,col);tri(a,c,d,col);
    }
    void box(V a,V size,M col){
        V q=a-size*.5,x={size.x,0,0},y={0,size.y,0},z={0,0,size.z};
        for(int j=0;j<=1;j++){
            V p=q+x*j;face(p,p+y,p+y+z,p+z,col);
            p=q+y*j;face(p,p+x,p+x+z,p+z,col);
            p=q+z*j;face(p,p+x,p+x+y,p+y,col);
        }
    }
    // Sweep an elliptical cross section along a joint or a pipe.
    void tube(V a,V b,double ra,double rb,M mat,double ratio=1,int count=10){
        V ax=(b-a).unit(),u=ax.cross(abs(ax.z)>.8?V{0,1,0}:V{0,0,1}).unit(),v=ax.cross(u)*ratio;
        V prev=u;
        for(int k=1;k<=count;k++){
            double angle=k*TAU/count;
            V next=u*cos(angle)+v*sin(angle);
            face(a+prev*ra,b+prev*rb,b+next*rb,a+next*ra,mat);
            face(a,a+prev*ra,a+next*ra,a,mat);
            face(b,b+prev*rb,b+next*rb,b,mat);
            prev=next;
        }
    }
    void rod(V a,V b,double r,M col,int n=7){tube(a,b,r,r,col,1,n);}
    void ball(V p,V size,M col,int n=12){
        auto slice=[&](double a,double b){return p+V{size.x*cos(a)*cos(b),size.y*sin(a)*cos(b),size.z*sin(b)};};
        for(int i=0;i<n;i++)for(int j=0;j<n/2;j++){
            double a=i*TAU/n,b=j*TAU/n-PI/2;
            face(slice(a,b),slice(a+TAU/n,b),slice(a+TAU/n,b+TAU/n),slice(a,b+TAU/n),col);
        }
    }
    void line(initializer_list<V> points,double radius,M col){
        auto p=points.begin();for(auto q=p+1;q!=points.end();q++){rod(*p,*q,radius,col);p=q;}
    }
    // Ground shadow and thin bands of lamp reflections on wet asphalt.
    void pool(V pos,double rx,double ry,int rgb_,double alpha,bool wet=false){
        V p=project(pos);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int i=y*w+x;
            if(depth[i]>-950)continue;
            double u=(x-p.x)*2/SS/rx,v=(y-p.y)*2/SS/ry;
            double a=max(0.,1-u*u-v*v)*alpha;
            if(wet)a*=.3+.7*pow(cos(floor(y/SS)*16.665),4);
            if(a>0&&a>depth[i]+1000){paint[i]=rgb(rgb_);depth[i]=-1000+a;}
        }
    }
    // All headings use the same ramps, so one moving sleeve cannot change
    // the palette of a whole pose. No dithering on moving silhouettes.
    static V ink(V c){
        static const V swatches[]={
            rgb(0x111923),rgb(0x1b2630),rgb(0x263642),rgb(0x384958),
            rgb(0x506674),rgb(0x738a91),rgb(0x94a9ad),rgb(0xb5c7c4),
            rgb(0x1b343b),rgb(0x235253),rgb(0x326b68),rgb(0x498782),
            rgb(0x70a8a2),rgb(0xa8bec5),rgb(0x19395a),rgb(0x326486),
            rgb(0x232929),rgb(0x373d37),rgb(0x53584c),rgb(0x737863),
            rgb(0x949e83),rgb(0xb9bd9e),rgb(0x566c62),rgb(0x85988a),
            rgb(0x26202a),rgb(0x423134),rgb(0x5d4340),rgb(0x80584a),
            rgb(0x9a7360),rgb(0xb28a6b),rgb(0xd4aa84),rgb(0xedd2ad),
            rgb(0x473132),rgb(0x604b3a),rgb(0x7b674e),rgb(0x95866a),
            rgb(0xb4a58b),rgb(0xd0c4ad),rgb(0xe1dac3),rgb(0xf9edd0),
            rgb(0x471d25),rgb(0x69292b),rgb(0x893835),rgb(0xad4737),
            rgb(0xc96044),rgb(0xe4815e),rgb(0x8b4d46),rgb(0xbd7660),
            rgb(0x70351f),rgb(0x995023),rgb(0xbe6325),rgb(0xe1832d),
            rgb(0xf2a343),rgb(0xffc463),rgb(0xffdb94),rgb(0xffefc1)
        };
        V best{};
        double distance=1e9;
        for(V value:swatches){
            V d=value-c;
            double score=d.x*d.x+1.45*d.y*d.y+.83*d.z*d.z;
            if(score<distance){distance=score;best=value;}
        }
        return best;
    }
    void emit(){
        vector<uint8_t> row(4*w/SS);
        for(int y=0;y<h;y+=SS){
            for(int x=0;x<w;x+=SS){
                double shadow=0,covered=0; V total,ground,core;
                double coreWeight=0;
                for(int iy=0;iy<SS;iy++)for(int ix=0;ix<SS;ix++){
                    int i=(y+iy)*w+x+ix;
                    if(depth[i]<-950){
                        double a=depth[i]+1000;
                        ground=ground+paint[i]*a;shadow+=a;continue;
                    }
                    int dark=0;double ao=0;
                    for(int offset:{1,-1,w,-w}){
                        for(int r:{2,6,12}){
                            int j=i+r*offset;
                            if(j<0||j>=w*h)continue;
                            float dz=depth[j]-depth[i];
                            if(r==2&&dz<-.14)dark++;
                            if(dz>r*.009+.012&&dz<.6)ao+=.046;
                        }
                    }
                    V color=paint[i]*(1-min(ao,.42));
                    if(dark)color=mix(color,{11,17,26},min(.67,.3*dark));
                    // Let the middle samples choose a single material at a
                    // seam instead of blending a strap into the raincoat.
                    double weight=(ix==1||ix==2?1.:.10)*(iy==1||iy==2?1.:.10);
                    core=core+color*weight;
                    coreWeight+=weight;
                    total=total+color;covered++;
                }
                // Solid pixel edges, with a little extra coverage for spokes
                // and mirror stems. Only ground shadows use partial alpha.
                bool solid=covered>=SS*SS*.34;
                int level=solid?8:int(round(8*shadow/(SS*SS)));
                V c;
                if(solid){
                    V center=core*(1/coreWeight);
                    V mean=total*(1/covered);
                    c=mix(mean,center,.93);
                    double lum=c.dot({.28,.58,.14});
                    c=c*1.15-V{lum,lum,lum}*.15;
                    c=c*1.12-V{8,8,8};
                    if(covered<13)c=mix(c,{17,25,35},covered<10?.62:.29);
                    c=ink(c);
                }else if(level>0)c=ink(ground*(1/shadow));
                int k=x/SS*4;
                row[k]=c.x;row[k+1]=c.y;row[k+2]=c.z;
                row[k+3]=uint8_t(round(level*255./8));
            }
            fwrite(row.data(),1,row.size(),stdout);
        }
    }
};
