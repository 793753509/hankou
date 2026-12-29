// Vehicle meshes in local metres. +X is the front; share the cast's camera, palette and z-buffer.
#include "traffic.hpp"
#include "people.hpp"
#include <cstdlib>
struct Fleet:Traffic {
    using Traffic::Traffic;
    const M glass{0x1a3042,.22},glint{0x578194,.41},bone{0xe3d9ba,.28},chrome{0xd1c8b3,.57},rubber{0x19202b};
    void car(int k,double length,double width){
        int colors[]={0,0,0xe1b664,0xb24735,0x455944,0x417186,0xddd4b9,0xe6ac35,0x145061,0xb9d3c9,0xf4dfc2,0x9c502a};
        M paint{colors[k],.32};
        bool mini=k==2,coupe=k==3,land=k==4,pick=k==5,van=k==6,bus=k==7,boxvan=k==8,
            rescue=k==9,mpv=k==10,flat=k==11,truck=boxvan||flat,work=truck||pick,high=van||rescue||bus||mpv;
        double l=length*.5,w=width*.5,r=mini?.255:coupe?.28:land||truck?.365:.314,wb=l-(mini?.53:truck?.65:bus?.88:.73);
        double sill=2*r+.085, belt=sill+(truck||high?.35:coupe?.045:.18),roof=truck?1.97:bus?2.26:rescue?2.16:van?1.89:mpv?1.68:land?1.79:mini?1.49:1.225;
        double back=truck?.43:pick?-.57:coupe?-l+.48:-l+.13;
        double nose=l-(truck||bus?.13:van||rescue?.53:mini?.51:mpv?.68:land?1.08:1.32);
        double rear=back+(coupe?.83:mini?.29:land?.06:.095),fore=nose-(truck?.23:bus?.26:land?.34:mini?.48:.66);
        double edge=w-(truck||bus?.052:.087),top=edge-(truck||bus?.046:.137);
        for(double x=-l+.22;x<l;x+=.47)pool({x,0,0},width*42,width*22,0x081018,.91);
        box({0,0,.47},{length-.12,width-.37,.38},rubber);
        for(int s:{-1,1}){
            for(double x:{-wb,wb}){
                wheel(x,s*(w-.098),r,.207,false);
                for(int i=0;i<16;i++){
                    auto edgePt=[&](int n){double t=PI*n/16;return V{x+(r+.056)*cos(t),w*s,r+(r+.044)*sin(t)};};
                    V a=edgePt(i),b=edgePt(i+1);
                    face(a,b,{b.x,b.y,sill},{a.x,a.y,sill},truck?steel:paint);
                    rod(a,b,.024,land?rubber:seal);
                }
            }
            for(auto span:{V{-l+.04,-wb-r-.05},V{-wb+r+.05,wb-r-.05},V{wb+r+.05,l-.04}}){
                double d=span.y-span.x,x=span.x+d/2;
                box({x,(w-.08)*s,(sill+.205)/2},{d,.16,sill-.205},truck?steel:paint);
                box({x,w*s,.253},{d,.04,.086},seal);
                if(land||pick)box({x,(w+.04)*s,.3},{d,.105,.039},rim);
            }
        }
        double tail=work?back:-l;
        box({(tail+l)*.5,0,(sill+belt)/2},{l-tail,width,belt-sill+.02},paint);
        // Hood bevel, boot lip and window reveals.
        face({nose,-edge,belt+.035},{nose,edge,belt+.035},{l,w,sill+.03},{l,-w,sill+.03},paint);
        for(int s:{-1,1}){
            auto bottom=[&](double u){return V{back+(nose-back)*u,s*edge,belt};};
            auto upper=[&](double u){return V{rear+(fore-rear)*u,s*top,roof};};
            face(bottom(0),bottom(1),upper(1),upper(0),glass);
            int count=truck||pick||mini||coupe?1:bus?5:mpv||van||rescue?3:2;
            for(int i=0;i<count;i++){
                double u=double(i)/count,v=double(i+1)/count;
                V a=bottom(u),b=bottom(v),c=upper(v),d=upper(u),off{0,s*.009,0};
                if((van||rescue)&&i==0)face(a+off,b+off,c+off,d+off,paint);
                else{
                    face(mix(a,d,.56)+off,mix(b,c,.71)+off,c+off,d+off,M{0x36515d,.29});
                    rod(mix(a,d,.55)+off,mix(b,c,.7)+off,.014,glint);
                }
                rod(a,d,i==0?.054:.044,i==0?paint:seal);
                rod(a,b,.025,chrome);rod(d,c,.057,paint);
                double x=a.x+.119;
                box({x,w*s,belt-.091},{.154,.035,.039},chrome);
                box({a.x,w*s,belt*.66},{.014,.012,belt*.62},seal);
            }
            rod(bottom(1),upper(1),.05,paint);
            box({nose-.09,s*(w+.062),belt+.096},{.139,.21,.109},paint);
            box({nose-.16,s*(w+.097),belt+.096},{.027,.126,.088},steel);
            if(rescue||mpv||bus){
                box({-.01,w*s,belt-.18},{length-.2,.022,.115},rescue?M{0xd44738}:bus?M{0x97412a}:M{0x377277});
                if(rescue)box({-1.12,w*s,belt-.17},{.104,.026,.373},0xd44738);
            }
            if(!truck)box({0,s*w,.378},{2*(wb-r-.06),.028,.042},land?rim:seal);
        }
        for(int s:{-1,1}){
            double a=s==1?nose:back,b=s==1?fore:rear;
            V u{a,-edge,belt},v{a,edge,belt},q{b,top,roof},p{b,-top,roof};
            face(u,v,q,p,glass);
            V off{.01*s,0,.002};
            face(mix(u,p,.68)+off,mix(v,q,.39)+off,q+off,p+off,M{0x375762,.21});
            rod(mix(u,p,.69)+off,mix(v,q,.4)+off,.014,glint);
            rod(u,v,.039,seal);rod(p,q,.055,paint);
            for(double y:{-.43,.12})rod({a+.03*s,y,belt+.04},{a+.03*s,y+.39,belt+.073},.017,black);
        }
        double center=(fore+rear)*.5;
        box({center,0,roof+.011},{fore-rear+.07,top*2,.071},mini?bone:paint);
        if(land||mpv||van){
            for(int s:{-1,1})rod({rear+.15,s*top*.84,roof+.107},{fore-.12,s*top*.84,roof+.107},.031,seal);
            for(double x:{rear+.27,fore-.28})rod({x,-top*.87,roof+.112},{x,top*.87,roof+.112},.025,steel);
        }
        if(land){
            rod({-l,0,.858},{-l-.174,0,.858},r,rubber,24);
            rod({-l-.16,0,.858},{-l-.19,0,.858},r*.71,rim);
        }
        if(coupe){
            box({center,0,roof+.05},{.57,1,.026},glass);
            for(int s:{-1,1})box({-l+.17,.44*s,.893},{.065,.053,.24},black);
            box({-l+.16,0,1.02},{.185,1.6,.052},paint);
        }
        if(rescue||bus){
            box({center-.25,0,roof+.128},{1.01,.91,.16},bone);
            for(int i=0;i<6;i++)box({center-.54+.12*i,0,roof+.214},{.062,.68,.021},steel);
            for(int s:{-1,1})box({fore-.09,s*.346,roof+.142},{.229,.663,.16},rescue?(s>0?brake:M{0x408cbe,0,.8}):seal);
        }
        if(work){
            double bed=back+l-.06,x=-l+bed/2;
            box({x,0,sill},{bed,width,.084},steel);
            if(boxvan){
                box({x,0,1.54},{bed,width+.04,1.61},bone);
                for(int s:{-1,1}){
                    box({x,(w+.03)*s,1.21},{bed,.04,.45},paint);
                    for(int i=0;i<15;i++)box({-l+.07+i*bed/15,(w+.052)*s,1.54},{.026,.013,1.54},rim);
                    box({-l-.04,s*.24,1.52},{.048,.04,1.48},seal);
                }
                for(int i=0;i<6;i++)box({x,(i-2.5)*.254,2.36},{bed-.2,.048,.027},rim);
            }else{
                for(int s:{-1,1}){
                    box({x,s*(w-.056),sill+.18},{bed,.114,.39},paint);
                    box({x,s*(w-.056),sill+.39},{bed,.122,.052},chrome);
                    for(int i=0;i<5;i++)box({-l+.13+i*bed*.203,w*s,sill+.2},{.031,.04,.36},seal);
                }
                box({-l,0,sill+.18},{.09,width,.38},paint);
                if(flat){
                    for(int i=0;i<8;i++){
                        double y=(i%4-1.5)*.324,z=sill+.205+(i/4)*.31;
                        rod({-l+.07,y,z},{back-.1,y,z},.147,0x986244,12);
                        rod({-l+.055,y,z},{-l+.07,y,z},.115,0xd8aa69);
                    }
                    for(double x:{-l+.36,back-.58})box({x,0,sill+.669},{.066,1.28,.034},black);
                }else for(int i=-3;i<=3;i++)box({x,i*.195,sill+.06},{bed-.09,.037,.028},rubber);
            }
        }
        for(int s:{-1,1}){
            box({s*l,0,.309},{.15,width-.06,.168},rubber);
            box({s*(l+.071),0,.349},{.053,width-.17,.044},rim);
            box({s*(l+.054),0,.55},{.093,width*.58,.229},seal);
            if(s>0)for(int n=0;n<3;n++)box({l+.102,0,.48+n*.066},{.035,width*.46,.026},rim);
            box({s*(l+.121),0,.387},{.029,.421,.129},M{mini?0x41815d:0x185d93,.06,.43});
            for(int t:{-1,1}){
                V q{s*(l+.048),t*(w-.213),coupe?.564:.619};
                if(land||mini)rod(q,q+V{.073*s,0,0},.133,s>0?lamp:brake,14);
                else box(q,{.112,.346,.14},s>0?lamp:brake);
                box({s*(l+.039),t*(w-.048),.607},{.099,.061,.133},amber);
            }
        }
    }
    void moto(int k,double length){
        int colors[]={0,0,0x377774,0xdd422a,0x533733,0xee7725,0xe2ce9a,0x88a6ac,0xd59929,0x4a78a3,0x7b2637,0x779047};
        M paint{colors[k],.29};
        bool retro=k==2,sport=k==3,cruiser=k==4,cross=k==5,cub=k==6,tour=k==7,
            electric=k==8,street=k==9,chop=k==10,cargo=k==11;
        double r=retro?.238:cross?.369:electric?.265:.312,wb=length*.5-r;
        double h=cruiser||chop?.604:cross?.87:.735;
        double handle=wb-(chop?.42:.2);
        for(double x=-wb;x<=wb+.01;x+=.31)pool({x,0,0},34,17,0x070d17,.86);
        for(int s:{-1,1}){
            double x=s*wb;
            wheel(x,0,r,(cruiser||chop)&&s<0?.206:.126,true);
            for(int i=0;i<10;i++){
                double a=.28+i*.238;
                auto fend=[&](double t){return V{x+(r+.046)*cos(t),0,r+(r+.046)*sin(t)+(cross?.115:0)};};
                box(fend(a),{.08,.161,.041},s==1?paint:seal);
            }
            V a{-wb,s*.094,r},b{wb,s*.096,r};
            rod(a,{-.14,s*.123,.314},.044,steel);
            rod(a,{-.333,s*.157,h},.028,chrome);
            rod(b,{handle,s*.11,.996},.031,rim);
            rod(b,mix(b,{handle,s*.11,.996},.6),.048,(cross||street)?paint:seal);
            rod({.154,.153*s,.298},{-.12,.16*s,h},.031,seal);
            rod({handle,0,.912},{handle-.1,.342*s,1.01},.026,chrome);
            rod({handle-.109,.25*s,1.01},{handle-.15,.384*s,1.021},.034,black);
            rod({handle-.1,s*.306,1.01},{handle-.025,s*.373,1.176},.012,chrome);
            ball({handle-.025,s*.373,1.176},{.032,.075,.041},glass);
        }
        if(cub||retro||electric||cargo){
            box({0,0,.273},{.96,.397,.096},rubber);
            ball({-.358,0,.499},{.444,.24,.252},paint);
            tube({handle,0,.971},{.263,0,.292},.062,.09,paint,2.57);
            if(cub)rod({-.34,0,.512},{.284,0,.416},.077,bone);
            if(retro)ball({.358,0,.636},{.112,.255,.313},paint);
            if(electric)box({-.088,0,.506},{.318,.281,.424},paint);
        }else{
            box({0,0,.444},{.623,.333,.373},seal);
            for(int i=0;i<5;i++)box({.12,0,.417+.049*i},{.218,.406,.019},steel);
            for(int s:{-1,1})rod({-.109,.173*s,.37},{-.109,.228*s,.37},.119,rim);
            ball({.173,0,h+.062},{.318,.197,.171},paint);
            rod({.191,0,h+.215},{.191,0,h+.239},.058,rim);
            for(int s:{-1,1})rod({.204,.149*s,.429},{-.223,.18*s,.25},.031,steel);
            rod({-.227,.238,.247},{-wb,.229,cross||sport?.628:.342},.075,chrome);
            if(sport||tour||cross){
                ball({handle+.075,0,.936},{.199,.252,.15},paint);
                face({handle+.21,-.16,1.024},{handle+.21,.16,1.024},{handle-.045,.139,tour?1.429:1.198},{handle-.045,-.139,tour?1.429:1.198},glint);
                for(int s:{-1,1})tube({handle-.02,s*.149,.82},{.06,s*.16,.375},.155,.116,paint,.54);
            }
        }
        ball({-.274,0,h},{.451,.174,.09},retro?M{0x714334}:black);
        rod({-.11,0,h-.113},{-wb,0,h-.016},.081,paint);
        if(chop||cruiser)rod({-wb,0,h},{-wb-.046,0,h+.223},.061,seal);
        if(tour||cargo||cruiser){
            for(int s:{-1,1}){
                box({-wb+.053,.262*s,h-.108},{.466,.194,.339},cargo?bone:paint);
                box({-wb+.053,.262*s,h+.038},{.482,.194,.051},black);
                box({-wb-.186,.262*s,h-.076},{.022,.162,.063},brake);
            }
        }
        if(cargo||tour)box({-wb,0,h+.211},{.502,.477,.375},cargo?paint:rubber);
        if(cub||electric){
            for(int s:{-1,1})box({wb+.041,.148*s,.81},{.316,.02,.223},steel);
            box({wb+.204,0,.819},{.024,.305,.224},seal);
            for(int i=0;i<7;i++)box({wb+.222,(i-3)*.045,.819},{.019,.009,.223},rim);
        }
        V nose{handle+(sport||tour||cross?.224:.082),0,.949};
        rod(nose,nose+V{.087,0,0},.105,seal,16);
        rod(nose+V{.086,0,0},nose+V{.101,0,0},.081,lamp,16);
        box({-wb-.164,0,h-.083},{.194,.196,.076},brake);
        box({-wb-.238,0,h-.15},{.038,.188,.103},bone);
    }
    void ride(int k,double length){
        // Seat, pegs and wrists follow the machine, with a lower tuck on the sport model.
        Person a(w/SS,h/SS,pivot,atan2(sa,ca),scale,org);
        a.dead=false;
        a.paint.swap(paint);a.depth.swap(depth);
        double height=k==4||k==10?.604:k==5?.87:.735;
        double x=k<=1?.84:0;
        V hip{x-.169,0,height+.17},top=hip+V{k==3?.31:k==4?.054:.187,0,k==3?.373:.46};
        a.ball(hip,{.156,.187,.124},a.pants);
        for(int s:{-1,1}){
            V foot{x+.067,s*.201,.337},knee{x+.208,s*.224,.609};
            a.tube(hip+V{0,.095*s,0},knee,.112,.082,a.pants);
            a.tube(knee,foot,.084,.056,a.pants);a.ball(foot,{.139,.075,.075},a.black);
            V sh=top+V{0,s*.187,-.023},hand{x+min(.479,length/2-.57),.316*s,1.031};
            a.arm(sh,Person::joint(sh,hand,{-.36,.33*s,-.97},.318),hand,s,0);
        }
        a.jacket(hip,top,{});
        a.head(top+V{.109,0,.195});
        a.paint.swap(paint);a.depth.swap(depth);
    }
};
int main(int argc,char** argv){
    if(argc!=5)return 2;
    int number=atoi(argv[1]);double len=atof(argv[2]),width=atof(argv[3]);int steps=atoi(argv[4]);
    bool car=number<12;
    int k=number%12;
    for(int rider=0;rider<(car?1:2);rider++)for(int i=0;i<steps;i++){
        double angle=i*TAU/steps,scale=car?.827:.94;
        double center=k>=2?0:(car?2.17:.82);
        V offset={-center*scale*cos(angle),-center*scale*sin(angle),0};
        Fleet v(car?256:144,car?210:144,car?V{128,128}:V{72,92},angle,scale,offset);
        if(k<2){if(car)v.sedan(k);else v.scooter(k);}
        else if(car)v.car(k,len,width);
        else v.moto(k,len);
        if(rider)v.ride(k,len);
        v.emit();
    }
}
