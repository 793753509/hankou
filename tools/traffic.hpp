#pragma once
#include "raster.hpp"

struct Traffic : Raster {
    using Raster::Raster;
    const M black{0x10151e},seal{0x242b34},rim{0xa8ada6,.44},steel{0x59717b,.65};
    const M lamp{0xffe8b7,0,.97},brake{0xe04327,0,.86},amber{0xff983b,0,.9};
    void wheel(double x,double y,double r,double width,bool bike){
        auto pt=[&](double yy){return V{x,y+yy,r};};
        auto disc=[&](double depth,double radius,M m){
            rod(pt(-width*depth),pt(width*depth),radius*r,m,28);
        };
        disc(.42,1,0x0d1115);disc(.51,.9,0x1b1f23);
        disc(.52,.7,0x090e13); disc(.54,.625,steel);disc(.56,.51,0x1d252c);
        for(int s:{-1,1}){
            V o=pt(.58*width*s);
            for(int i=0;i<(bike?6:9);i++){
                double a=i*TAU/(bike?6:9);
                tube(o,o+V{cos(a)*.57*r,0,sin(a)*.57*r},r*.11,r*.058,rim);
            }
            rod(o,o+V{0,.01*s,0},r*.225,rim);
            rod(o,o+V{0,.02*s,0},r*.119,black);
        }
    }
    void scooter(bool delivery){
        M red=delivery?M{0x348482,.46}:M{0xb73225,.41};
        M dark=delivery?M{0x154854}:M{0x631d28};
        M ivory{0xe7d6b8,.23};
        for(double x=.16;x<1.62;x+=.22)pool({x,0,0},36,15,0x08101a,.83);
        for(double x:{.26,1.37}){
            wheel(x,0,.239,.119,true);
            for(int s:{-1,1}){
                V hub{x,.076*s,.239};
                rod(hub,hub+V{0,.028*s,0},x<1?.129:.064,steel,16);
                for(int i=0;i<9;i++){
                    double a=(i+.5)*.286,b=a+.286;
                    V p{x+.28*cos(a),0,.239+.28*sin(a)},q{x+.28*cos(b),0,.239+.28*sin(b)};
                    V off{0,.092*s,-.017};
                    face(p,q,q+off,p+off,x<1?seal:red);
                    rod(p+off,q+off,.009,dark);
                }
            }
        }
        // Battery, footwell, stand and trailing arm.
        box({.82,0,.214},{.79,.351,.116},dark);
        box({.862,0,.284},{.789,.395,.059},seal);
        for(int i=0;i<6;i++)box({.765+.054*i,0,.315},{.013,.325,.01},steel);
        for(int s:{-1,1}){
            rod({.26,s*.139,.24},{.69,s*.139,.247},.042,seal);
            rod({.27,s*.128,.234},{.433,s*.148,.56},.025,steel);
            for(int k=0;k<7;k++)
                rod({.34+k*.012,s*.154,.378+k*.024},{.347+k*.012,s*.154,.388+k*.024},.034,rim);
            rod({.656,.09*s,.228},{.53,s*.188,.02},.018,seal);
            rod({1.37,.092*s,.235},{1.273,.092*s,.687},.024,rim);
            rod({1.37,.092*s,.235},{1.314,.092*s,.485},.034,seal);
        }
        ball({.393,0,.565},{.373,.211,.165},red);
        tube({.622,0,.277},{.433,0,.61},.119,.213,red,1.14);
        ball({.36,0,.727},{.357,.198,.088},black);
        ball({.323,0,.763},{.269,.198,.058},0x372b26);
        ball({.601,0,.744},{.138,.164,.044},seal);
        for(int s:{-1,1}){
            line({{.012,s*.155,.699},{-.046,s*.181,.801},{.212,s*.198,.813}},.014,rim);
            line({{.077,s*.145,.591},{.248,s*.208,.581},{.502,s*.208,.52}},.013,ivory);
            ball({.074,s*.154,.604},{.057,.035,.034},amber,8);
        }
        box({.006,0,.625},{.066,.224,.08},brake);
        box({-.021,0,.511},{.026,.168,.113},0x21516a);
        // Curved front fairing with cream inlay.
        tube({1.085,0,.293},{1.236,0,.808},.105,.139,red,1.60,16);
        tube({1.25,0,.475},{1.34,0,.792},.064,.089,ivory,1.1);
        for(int s:{-1,1}){
            line({{.948,s*.186,.244},{1.166,s*.18,.428},{1.252,s*.22,.781}},.015,red);
            ball({1.323,s*.149,.749},{.043,.039,.076},amber,10);
        }
        rod({1.24,0,.754},{1.17,0,1.029},.068,black);
        ball({1.197,0,1.042},{.137,.204,.106},red);
        rod({1.266,0,1.036},{1.336,0,1.036},.094,rim,18);
        rod({1.333,0,1.036},{1.35,0,1.036},.073,lamp,18);
        for(int s:{-1,1}){
            rod({1.168,0,1.044},{1.111,s*.416,1.07},.019,rim);
            rod({1.139,s*.247,1.061},{1.062,s*.419,1.07},.033,black);
            line({{1.128,s*.212,1.08},{1.16,s*.285,1.231},{1.185,s*.362,1.284}},.018,steel);
            ball({1.185,s*.362,1.284},{.026,.07,.055},black,10);
            ball({1.208,s*.362,1.29},{.013,.058,.041},steel,10);
            line({{1.145,s*.236,1.068},{1.202,s*.274,1.041},{1.157,s*.406,1.026}},.009,rim);
        }
        // Steel mesh basket and an elastic cord.
        box({1.525,0,.606},{.291,.327,.035},seal);
        for(int j=0;j<4;j++){
            double z=.614+j*.08,x=1.682+j*.012,y=.162+j*.01;
            line({{1.378,-y,z},{x,-y,z},{x,y,z},{1.378,y,z},{1.378,-y,z}},.011,black);
        }
        for(int i=-3;i<=3;i++){
            rod({1.681,i*.052,.606},{1.719,i*.063,.864},.008,seal);
            rod({1.535+i*.048,.162,.606},{1.547+i*.053,.193,.864},.007,seal);
        }
        if(delivery){
            box({.084,0,1.005},{.458,.489,.382},0xcf9233);
            box({.084,0,1.181},{.479,.513,.07},black);
            box({.084,0,1.223},{.468,.496,.024},0xe6ab3c);
            for(double x:{-.055,.22})box({x,0,1.023},{.035,.509,.414},seal);
        }else pool({1.795,0,0},22,10,0xfacd8e,.38,true);
    }
    void sedan(bool wagon){
        M paint= wagon?M{0x773331,.32}:M{0x879ea4,.37};
        M taxi= wagon?paint:M{0x237278,.18};
        M edge= wagon?M{0xb15a4c,.24}:M{0xb2c2c3,.38};
        M low= wagon?M{0x4c292b}:M{0x465963,.25};
        for(double x=.47;x<4.19;x+=.24){
            pool({x,.055,0},75,39,0x050b14,.88);
            pool({x,.055,0},83,50,0x090e18,.41);
        }
        for(double x:{.79,3.49})for(int s:{-1,1}){
            pool({x,s*.795,0},23,9,0x050913,.92);
            wheel(x,.786*s,.338,.217,false);
        }
        // Sills and rocker panels stop at the wheel arches.
        box({2.18,0,.437},{4.28,1.30,.48},black);
        for(int s:{-1,1}){
            for(auto span: {V{.055,.381},V{1.20,3.08},V{3.9,4.305}}){
                double length=span.y-span.x;
                box({span.x+length/2,.798*s,.482},{length,.205,.475},taxi);
                box({span.x+length/2,.804*s,.25},{length,.20,.091},low);
                box({span.x+length/2,.896*s,.47},{length,.026,.047},seal);
            }
            for(double x:{.79,3.49}){
                for(int i=0;i<16;i++){
                    double a=i*PI/16,b=a+PI/16;
                    V p{x+cos(a)*.405,s*.901,.334+sin(a)*.405};
                    V q{x+cos(b)*.405,s*.901,.334+sin(b)*.405};
                    face(p,q,{q.x,q.y,.83},{p.x,p.y,.83},taxi);
                    rod(p,q,.017,low);
                    rod(p+V{0,.004*s,.021},q+V{0,.004*s,.021},.009,edge);
                }
            }
        }
        // Ring sections across the car, including the hood, shoulder bevel and boot.
        vector<array<double,3>> slices={{.018,.802,.78},{.11,.892,.876},{.73,.9,.905},
            {1.31,.90,.935},{2.46,.90,.89},{3.23,.90,.866},{4.08,.886,.756},{4.33,.807,.625}};
        auto section=[](array<double,3> v,int s){
            double x=v[0],y=v[1]*s,z=v[2];
            return array<V,5>{{{x,y,.59},{x,y,z-.095},{x,.95*y,z-.027},{x,.81*y,z},{x,0,z+.017}}};
        };
        for(int s:{-1,1}){
            for(size_t j=1;j<slices.size();j++){
                auto p=section(slices[j-1],s),q=section(slices[j],s);
                for(int k=0;k<4;k++)face(p[k],q[k],q[k+1],p[k+1],k==1?edge:(k==0?taxi:paint));
                if(j>=6)rod(p[3],q[3],.009,low);
            }
        }
        // The cabin tapers toward its roof. Glass, seals and reflective bands
        // are laid on the actual slope rather than on the vertical side.
        double rear=wagon?.18:.72, roofBack=wagon?.45:1.46;
        for(int s:{-1,1}){
            V a{rear,s*.827,.908},b{3.23,s*.827,.862},c{2.52,s*.665,1.343},d{roofBack,s*.665,1.38};
            face(a,b,c,d,black);
            auto window=[&](V p,V q,V r,V t){
                face(p,q,r,t,M{0x162b39,.1});
                auto u=mix(p,t,.51),v=mix(q,r,.6);
                face(u,v,r,t,M{0x34515e,.16});
                face(mix(p,t,.7),mix(q,r,.79),mix(q,r,.83),mix(p,t,.75),0x53707a);
                rod(p,q,.018,rim);rod(q,r,.033,seal);rod(r,t,.022,black);rod(t,p,.025,seal);
            };
            V g{2.03,.827*s,.892},h{2.03,.665*s,1.361};
            window(a,g,h,d);window(g,b,c,h);
            if(wagon)rod({1.08,s*.83,.903},{1.04,s*.67,1.369},.039,seal);
            rod(g,h,.049,black);
            rod(a,d,.073,paint);rod(c,b,.049,edge);
            rod(d,c,.046,edge);
            for(double x:{1.16,2.035,3.03}){
                double bottom=x<1.2?.68:.254;
                rod({x,.906*s,bottom},{x,.906*s,.801},.015,black);
                rod({x,.906*s,.801},{x-.025,.837*s,.896},.015,black);
            }
            for(double x:{1.38,2.21}){
                box({x,.913*s,.744},{.184,.033,.046},seal);
                box({x,.936*s,.754},{.153,.026,.019},rim);
            }
            rod({2.97,s*.803,.914},{2.90,s*1.007,.969},.033,black);
            ball({2.878,1.007*s,.994},{.096,.112,.062},paint);
            // Side scuffs and a thin line of grit along each rocker panel.
            for(int i=0;i<23;i++){
                double x=1.26+.075*i;
                double z=.278+.017*(1+sin(i*13.8));
                rod({x,.907*s,z},{x+.052,.907*s,z+.021*cos(2*i)},.009,low);
            }
        }
        for(int end:{0,1}){
            auto glass=[&](double w,double t){
                return mix({end?3.23:rear,w*.827,end?.862:.908},
                    {end?2.52:roofBack,w*.665,end?1.343:1.38},t);
            };
            auto band=[&](double a,double b,int c){
                face(glass(-1,a),glass(1,a),glass(1,b),glass(-1,b),M{c,0,.4});
            };
            band(0,.08,0x13212c);band(.08,.6,0x213744);band(.6,.91,0x385462);band(.91,1,0x1a2833);
            auto streak=[&](double a,double b,double width){
                face(glass(a,.12),glass(a+width,.12),glass(b+width,.89),glass(b,.89),M{0x58717c,0,.57});
            };
            streak(-.58,-.86,.16);streak(-.38,-.66,.036);streak(.76,.47,.06);
            for(double c:{-.69,.13})rod(glass(c,.064),glass(c+.578,.164),.017,black);
            if(end&&!wagon){
                V crack=glass(.48,.51);
                for(int i=0;i<7;i++){
                    double a=i*TAU/7;
                    line({crack,glass(.48+.1*cos(a),.51+.11*sin(a)),glass(.48+.21*cos(a+.19),.51+.29*sin(a+.19))},.006,0xa8c5c4);
                }
            }
        }
        for(int s:{-1,1}){
            face({roofBack,s*.68,1.38},{2.52,s*.68,1.343},{2.52,0,1.376},{roofBack,0,1.408},paint);
            rod({roofBack,.621*s,1.397},{2.53,.621*s,1.36},.011,low);
            if(wagon)line({{.64,.52*s,1.407},{.72,.52*s,1.49},{2.31,.52*s,1.463},{2.39,.52*s,1.379}},.028,seal);
        }
        for(int s:{-1,1}){
            double end=s==1?4.30:.047;
            auto bar=[&](double y,double z,double width,double high,double offset,M m){
                box({end+s*offset,y,z},{.065,width,high},m);
            };
            bar(0,.46,1.66,.42,0,low);
            bar(0,.424,1.643,.115,.047,taxi);
            bar(0,.23,1.59,.07,.026,seal);
            bar(0,.322,.96,.084,.042,black);
            bar(0,.589,.872,.165,.043,black);
            if(s>0)for(int k=0;k<3;k++)bar(0,.541+k*.052,.84,.012,.081,steel);
            else {
                bar(0,.691,1.658,.046,.066,paint);
                bar(0,.52,1.568,.028,.078,low);
                bar(0,.631,.61,.024,.084,rim);
            }
            bar(0,.583,.09,.068,.102,rim);
            bar(0,.419,.42,.138,.088,seal);
            bar(0,.416,.385,.113,.103,M{0x175395,0,.6});
            for(int k=0;k<6;k++)bar(-.148+.056*k,.42,.023,.046,.115,M{0xdde3d7,0,.8});
            for(int l:{-1,1}){
                bar(l*.628,.595,.39,.161,.052,seal);
                bar(l*.606,.601,.292,.112,.071,s<0?brake:lamp);
                bar(l*.785,.589,.055,.119,.069,amber);
                bar(l*.67,.601,.028,.112,.074,s<0?rim:0xcdad77);
                bar(l*.667,.324,.115,.047,.065,rim);
                if(s>0&&!wagon)pool({4.59,.62*l,.0},34,15,0xffb566,.47,true);
                if(s<0&&wagon)pool({-.22,.62*l,0},31,15,0xff3115,.37,true);
            }
        }
        // Small dents and paint chips on the exposed hood.
        line({{3.44,.48,.855},{3.61,.32,.843},{3.84,.39,.812}},.011,low);
        line({{3.64,.57,.84},{3.87,.45,.812},{3.98,.45,.799}},.009,edge);
        if(!wagon){
            box({2,0,1.412},{.27,.72,.053},black);
            box({2,0,1.503},{.222,.65,.14},M{0xffbd49,.13,.49});
            box({2.112,0,1.495},{.008,.512,.121},0x132b35);
            // Amber roof lamp with a tiny four-letter stencil.
            int mask[]={7,2,2,2,2,2,5,7,5,5,5,5,2,5,5,7,2,2,2,7};
            for(int k=0;k<4;k++)for(int i=0;i<5;i++)for(int j=0;j<3;j++)
                if((mask[5*k+i]>>(2-j))&1)box({2.121,.207-(k*4+j)*.029,1.535-i*.021},{.012,.029,.024},lamp);
            for(int i=0;i<12;i++)if(i%2==0)
                box({2.275+i*.046,.911,.658},{.047,.025,.049},M{0xfad293,0,.76});
        }
        mt19937 rng(59);
        auto noise=[&](){return double(rng()%1001)/1000;};
        for(int i=0;i<48;i++){
            double x=1.24+noise()*1.78,z=.26+pow(noise(),3)*.41;
            ball({x,wagon?-.909:.909,z},{.01+noise()*.043,.006,.005+noise()*.012},
                i%3?M{0x453834}:M{0x98735b},6);
        }
        for(int k=0;k<36;k++){
            double x=roofBack+.08+noise()*(2.44-roofBack),y=noise()-.5;
            double z=1.41-.031*(x-roofBack)/(2.52-roofBack)-.042*abs(y);
            rod({x,y,z},{x+.021,y+.006,z},.007,k%3==1?edge:low);
        }
    }
};
