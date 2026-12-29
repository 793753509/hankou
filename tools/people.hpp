#pragma once
#include "raster.hpp"

// Forward +X, right +Y. Two-bone inverse kinematics keep elbows and
// knees on the correct side of a joint in every camera direction.
struct Person: Raster {
    using Raster::Raster;
    bool dead;
    // The default render stays byte-identical for the base cast and player.
    enum Resident { Original=-1, Porter, Medic, Courier, Cook, Dancer, Guard, Residents };
    Resident resident=Original;
    double build=1, height=0, lean=0;
    void uniform();
    void haircut(V o);
    void workwear(V hip,V top,V sway);
    void sleeve(V shoulder,V elbow,V wrist,int s);
    M skin{0xcf8661},cheek{0xfcbb86},hair{0x302129};
    const M black{0x0d121a},web{0x202530},metal{0xa59e80,.31},blood{0x64191c},rust{0x8a2926};
    M coat{0xe7801c},fold{0x9d4311},light{0xffb540},pants{0x30475a},seam{0x19293c};
    static V joint(V a,V b,V dir,double length){
        V d=b-a;
        V bend=(dir-d.unit()*dir.dot(d.unit())).unit();
        return (a+b)*.5+bend*sqrt(max(0.,length*length-d.dot(d)*.25));
    }
    // Tailored panels form rings around the body. Radius X and radius Y
    // describe the front/back depth and width respectively.
    void panel(V a,V b,V ra,V rb,M col,int n=14){
        auto p=[](V o,V r,double t){return o+V{cos(t)*r.x,sin(t)*r.y,0};};
        for(int i=0;i<n;i++){
            double k=i*TAU/n,j=(i+1)*TAU/n;
            face(p(a,ra,k),p(a,ra,j),p(b,rb,j),p(b,rb,k),col);
            face(a,p(a,ra,k),p(a,ra,j),a,col);
            face(b,p(b,rb,k),p(b,rb,j),b,col);
        }
    }
    void head(V o){
        // Jaw below a forward projecting brow. Hairline follows the skull.
        V chin=o+V{.059,0,-.088};
        ball(o,{.116,.11,.136},skin,16);
        ball(chin,{.076,.078,.057},dead?M{0x726d57}:M{0x8c513a});
        ball(chin+V{.014,0,-.009},{.065,.073,.041},dead?M{0x918d77}:skin);
        ball(o+V{.065,0,-.022},{.065,.091,.081},skin);
        for(int s:{-1,1}){
            ball(o+V{.015,.099*s,-.029},{.022,.018,.033},skin,10);
            if(!dead||s<0)ball(o+V{-.023,.083*s,.009},{.065,.022,.071},hair,10);
            ball(o+V{.101,.047*s,-.035},{.033,.041,.033},dead?M{0x8d927b}:cheek,10);
            ball(o+V{.119,.046*s,-.018},{.022,.028,.017},dead?black:M{0x442626},10);
            if(dead)ball(o+V{.138,.048*s,-.017},{.013,.015,.014},M{0xffbd6b,0,1},8);
            rod(o+V{.135,.016*s,-.004},o+V{.105,.079*s,.009},.011,dead?M{0x62564a}:hair);
        }
        tube(o+V{.13,0,.009},o+V{.151,0,-.046},.009,.018,cheek);
        if(dead){
            ball(o+V{.134,0,-.086},{.016,.05,.041},blood,10);
            ball(o+V{.148,0,-.083},{.009,.037,.028},black,10);
            rod(o+V{.158,-.024,-.066},o+V{.158,.025,-.066},.006,0xc5ac75);
            line({o+V{.13,.022,-.099},o+V{.122,.043,-.134},o+V{.072,.035,-.149}},.011,rust);
            ball(o+V{.009,.092,.043},{.051,.019,.053},blood,10);
            ball(o+V{.039,.092,.068},{.022,.022,.017},rust,8);
        }else {
            rod(o+V{.139,-.028,-.082},o+V{.139,.029,-.082},.008,0x653935);
            ball(o+V{.104,0,-.12},{.034,.064,.018},0x644235,10);
        }
        if(resident!=Original){haircut(o);return;}
        ball(o+V{-.03,dead?-.023:0,.076},{.132,dead?.098:.118,.099},hair,16);
        ball(o+V{-.089,0,.006},{.062,.089,.111},hair,12);
        // Swept hair, uneven at the temples on the pursuer.
        for(int k=0;k<11;k++){
            double a=(k-5)*.245;
            if(dead&&k>6)continue;
            V root=o+V{.026*cos(a),.095*sin(a),.132-.034*abs(sin(a))};
            V tip=o+V{.122*cos(a),.109*sin(a)+.019,.042+.021*cos(5*k)};
            M col=k%3==1?(dead?M{0x5c554a}:M{0x503634}):hair;
            tube(root,tip,.044,.009,col);
            tube(root,root+V{-.092,-.017,.016*sin(k)},.041,.014,col);
        }
        if(!dead){
            // Small torch strapped above the brow.
            line({o+V{-.09,.085,.04},o+V{.03,.116,.043},o+V{.12,.078,.044},
                o+V{.126,-.063,.044},o+V{.03,-.116,.043},o+V{-.09,-.085,.04}},.014,0x322f2c);
            box(o+V{.133,-.014,.049},{.035,.093,.054},web);
            box(o+V{.156,-.014,.049},{.018,.059,.03},M{0xffdf99,0,.91});
        }
    }
    void leg(V hip,V foot,int s,double lift){
        V knee=joint(hip,foot,{1,.17*s,0},.436);
        V mid=mix(hip,knee,.51);
        tube(hip,mid,.102*build,.094*build,pants);
        tube(mid,knee,.099*build,.072,pants);
        ball(hip,{.1,.106,.111},pants);
        ball(knee,{.08,.078,.08},seam);
        V calf=mix(knee,foot,.45);
        tube(knee,calf,.074,.078,pants);
        tube(calf,foot,.079,.054,pants);
        for(double amount:{.1,.64,.75}){
            V q=mix(knee,foot,amount);
            tube(q,q+(foot-knee)*.068,.078,.069,amount==.1?pants:seam);
        }
        if(dead){
            ball(knee+V{.06,0,0},{.027,.066,.057},0x825448,9);
            rod(knee+V{.078,-.043,.026},knee+V{.091,.034,-.012},.018,blood);
            if(s<0)tube(mid,mid+(knee-hip)*.2,.103,.096,0x402b28);
        }else{
            ball(knee+V{.045,0,0},{.048,.072,.07},0x3f5060,10);
            V pocket=mid+V{0,.086*s,.009};
            box(pocket,{.15,.053,.141},0x273742);
            box(pocket+V{0,.009*s,.047},{.165,.058,.054},0x455765);
            box(pocket+V{0,.042*s,.043},{.025,.018,.024},metal);
        }
        // Boots pivot as the heel rises. No leg ends in a round cap.
        V toe=foot+V{.12-lift*.063,.016*s,-.037-lift*.088};
        M boot=dead?M{0x2c2524}:M{0x513832};
        if(resident==Cook||resident==Courier){
            boot=resident==Cook?M{0x193334}:M{0x1e242e};
            tube(foot,mix(foot,knee,.77),.078,.096,boot);
            tube(mix(foot,knee,.69),mix(foot,knee,.77),.096,.099,light);
        }else if(resident==Medic||resident==Dancer)boot=resident==Medic?M{0xa8aca1}:M{0x6e2425};
        tube(foot,mix(foot,knee,.27),.083,.077,boot);
        ball(foot,{.085,.081,.075},boot);
        ball(toe,{.106,.079,.057},boot);
        rod(foot,toe,.071,boot);
        V a=foot+V{-.036,0,-.065},b=toe+V{.028,0,-.034};
        tube(a,b,.077,.078,black,.34);
        for(int i=0;i<3;i++){
            auto p=mix(foot,toe,.23+.17*i)+V{.006,0,.061};
            rod(p+V{0,-.043,0},p+V{0,.043,0},.007,dead?seam:metal);
        }
    }
    void base_sleeve(V shoulder,V elbow,V wrist,int s){
        V upper=elbow-shoulder,lower=wrist-elbow;
        ball(shoulder,{.099,.091,.104},coat);
        tube(shoulder,elbow,.09,.066,coat);
        ball(elbow,{.072,.069,.068},fold);
        if(dead){
            double tear=s==1?.59:.92;
            V cuff=shoulder+upper*tear;
            tube(cuff,elbow,.067,.054,skin);
            tube(shoulder+upper*(tear-.1),cuff,.084,.079,blood);
            tube(elbow,wrist,.067,.039,skin);
            tube(elbow+lower*.31,elbow+lower*.47,.063,.051,rust);
            for(int i=0;i<4;i++){
                V spot=cuff+V{sin(i)*.058,.05*s,cos(i)*.036};
                tube(spot,spot+V{0,0,-.07+.02*i},.023,.005,i%2?blood:fold);
            }
        }else{
            tube(elbow,wrist,.078,.046,coat);
            tube(shoulder+upper*.37,shoulder+upper*.525,.087,.08,M{0xffdf98,.12});
            tube(shoulder+upper*.55,shoulder+upper*.61,.08,.079,fold);
            tube(elbow+lower*.25,elbow+lower*.32,.079,.07,fold);
            tube(elbow+lower*.67,elbow+lower*.78,.064,.061,light);
            tube(elbow+lower*.82,wrist,.06,.056,web);
            if(s>0){
                V badge=shoulder+upper*.221+V{0,.085,.005};
                box(badge,{.078,.021,.068},0x113e45);
                box(badge+V{0,.014,0},{.052,.01,.014},metal);
            }
        }
    }
    void arm(V shoulder,V elbow,V wrist,int s,double thrust){
        if(resident!=Original)sleeve(shoulder,elbow,wrist,s);
        else base_sleeve(shoulder,elbow,wrist,s);
        V hand=wrist+(dead?V{.05,0,-.016}:(wrist-elbow).unit()*.047);
        ball(hand,{.063,.045,.056},dead?skin:web,10);
        if(dead){
            for(int f=-1;f<=2;f++){
                V knuckle=hand+V{.039,f*.021-.012,-.013+.008*f};
                V tip=knuckle+V{.055+.013*cos(f),.011*f,-.051+.056*thrust};
                tube(knuckle,tip,.014,.012,skin,1,6);
                tube(tip,tip+V{.009,0,-.027},.011,.007,blood,1,6);
            }
        }else ball(hand+V{.032,-.033*s,-.005},{.031,.023,.032},0x956d52,8);
    }
    void jacket(V hip,V top,V sway){
        if(resident!=Original){workwear(hip,top,sway);return;}
        V delta=top-hip;
        V waist=hip+delta*.32, chest=hip+delta*.8;
        panel(hip,waist,{.164,.221},{.147,.201},coat);
        panel(waist,chest,{.15,.2},{.169,.229},coat);
        panel(chest,top+V{0,0,.042},{.169,.229},{.145,.213},coat);
        panel(hip,hip+delta*.054,{.166,.221},{.17,.223},fold);
        if(dead){
            panel(hip+delta*.04,hip+delta*.11,{.173,.225},{.167,.222},0x463133);
            for(int i=0;i<13;i++){
                double a=i*TAU/13;
                V rag=hip+V{.15*cos(a),.205*sin(a),.012};
                tube(rag,rag+V{.016*cos(a),.012*sin(a),-.061-.047*cos(i*7)},.052,.009,i%3?coat:fold);
            }
            ball(top+V{.083,0,.034},{.094,.124,.09},blood);
            for(int i=0;i<24;i++){
                double a=i*2.39;
                V center=chest+V{.133,.06,.009};
                ball(center+V{.027*cos(a),.084*sin(a),sin(7*a)*.128},{.024,.031,.041},i%2?rust:blood,8);
            }
            for(int i=0;i<11;i++){
                V p=hip+delta*(.28+.57*abs(cos(i*8.3)))+V{-.047,.194,.017};
                ball(p+V{.05*sin(i*2.66),0,0},{.028,.014,.038},i%2?fold:blood,8);
            }
            ball(chest+V{-.15,-.029,.01},{.042,.127,.143},0x4f302e);
            for(int k=0;k<3;k++)rod(chest+V{-.186,-.119,.1-.044*k},chest+V{-.186,.048,-.024-.052*k},.014,rust);
            for(int s:{-1,1})
                tube(top+V{.119,.115*s,.052},chest+V{.159,.075*s,-.03},.066,.009,0x998d73);
        }else{
            // High collar, folded hood, storm zip and webbing harness.
            ball(top+V{-.091,0,.021},{.152,.22,.106},fold);
            ball(top+V{-.096,0,.063},{.139,.212,.084},light);
            rod(top,top+V{0,0,.096},.149,coat);
            line({hip+V{.162,0,0},waist+V{.155,0,0},chest+V{.17,0,0},top+V{.135,0,.057}},.012,web);
            for(int s:{-1,1}){
                line({waist+V{.045,s*.192,0},chest+V{.141,s*.146,0},
                      top+V{.094,.171*s,.058},top+V{-.131,.155*s,.057}},.035,web);
                V buckle=chest+V{.159,.144*s,-.014};
                box(buckle,{.045,.065,.047},metal);
                box(buckle+V{.023,0,0},{.009,.037,.021},black);
                rod(hip+V{.139,.107*s,.019},waist+V{.102,.133*s,-.012},.013,fold);
            }
            box(waist+V{.143,-.071,.054},{.05,.102,.082},fold);
            V bag=hip+delta*.576+V{-.19,0,0}+sway;
            M canvas{0x42554a},trim{0x273535};
            panel(bag+V{0,0,-.226},bag+V{0,0,.168},{.118,.156},{.149,.192},trim);
            ball(bag+V{-.023,0,.112},{.153,.189,.125},canvas);
            box(bag+V{-.098,0,-.013},{.113,.356,.271},canvas);
            box(bag+V{-.154,0,-.066},{.075,.291,.174},0x76674c);
            box(bag+V{-.194,0,-.01},{.026,.312,.062},trim);
            box(bag+V{-.213,0,.013},{.012,.102,.028},light);
            for(int s:{-1,1}){
                box(bag+V{-.159,.115*s,.052},{.038,.027,.247},trim);
                box(bag+V{-.194,.115*s,.084},{.02,.044,.042},metal);
                V side=bag+V{-.026,.173*s,-.083};
                rod(side+V{0,0,-.084},side+V{0,0,.089},.054,s>0?steelBottle():trim);
                rod(side+V{0,0,.089},side+V{0,0,.119},.04,black);
            }
            rod(bag+V{-.055,-.215,.212},bag+V{-.055,.215,.212},.067,0x846c4d);
            for(double y:{-.145,.125})rod(bag+V{-.055,y,.212},bag+V{-.055,y+.028,.212},.069,black);
        }
    }
    M steelBottle(){return {0x739b99,.52};}

    // Each clip covers one complete cycle. The baker exports these counts
    // with the atlas, so the playback code uses the same frame boundaries.
    static constexpr int directions=16, idleCount=8, cycle=20, specialCount=12, settleCount=4;
    static constexpr int walk=idleCount, jog=walk+cycle, action=jog+cycle;
    static constexpr int stop=action+specialCount, poses=stop+2*settleCount;
    static constexpr double walkLength=1.36, runLength=2.02, limpLength=1.16, chaseLength=1.64;

    // -1 normal gait. Combat strip is baked separately from locomotion.
    void pose(bool infected,int frame,int style=-1,double t0=0,int actionTake=-1){
        double thrust=style<0?0:sin(t0*PI);
        double follow=.5-.5*cos(t0*PI);
        bool gun=style==1,shove=style==2,fall=style==6;
        // Anticipation, contact, follow-through and recovery use separate clocks.
        // Keep the supporting foot planted. The other foot lands before the hand.
        auto ease=[&](double a,double b){double q=clamp((t0-a)/(b-a),0.,1.);return q*q*(3.-2*q);};
        bool melee=actionTake>=0;
        int lead=(!style && actionTake==1)?-1:1;
        double draw=ease(0,.18)*(1-ease(.18,.38));
        double plant=ease(.07,.33)*(1-ease(.61,1));
        double release=ease(.14,.40)*(1-ease(.41,.78));
        double swingPhase=ease(.16,.62),settle=ease(.57,1);
        double twist=(actionTake==1?-1:1)*(.152*release-.123*draw-.08*(1-settle)*swingPhase);
        if(melee)thrust=release;
        if(fall){pitch=-1.49*follow;thrust=0;}
        dead=infected;
        if(dead){
            skin=0x94a28a;cheek=0xbdbea1;hair=0x2b2929;
            coat=0xc4bda7;fold=0x756353; pants=0x485045;seam=0x313530;
            if(resident!=Original)uniform();
        }
        bool idle=frame<walk,fast=frame>=jog&&frame<action;
        bool special=frame>=action&&frame<stop,settling=frame>=stop;
        bool climb=special&&!dead;
        double phase=idle?double(frame)/idleCount:special?double(frame-action)/specialCount:
            settling?(frame-stop<settleCount?0:.5):double((frame-walk)%cycle)/cycle;
        double t=phase*TAU;
        double run=idle||special?0:settling?1.-((frame-stop)%settleCount+1.)/(settleCount+1):1.;
        double rush=dead&&special?pow(.5-.5*cos(t),2):0;
        double vault=climb?sin((frame-action)*PI/(specialCount-1)):0;
        double breath=idle?sin(t):0;
        // Compression on contact, weight over the supporting leg, then extension.
        double bob=(fast?.043:.025)*cos(2*t-.72)*run;
        double side=run*(dead?.044:.024)*sin(t+.26)+.009*breath;
        double limp=dead?run*sin(t-.64):0;
        V hip={-.046,side,.922-bob-(dead?.055:0)-(fast?.032:0)-.173*vault+.025*limp};
        V top=hip+V{dead?.19+.064*limp+rush*.16-.027*breath:(fast?.166:.061)+.174*vault+.013*run*sin(2*t),
            side*(dead?1.05:.45),.516-(dead?.049:0)-.084*vault+.018*breath-.012*run*cos(2*t-1.45)};
        if(melee){
            double dip=actionTake==2?.075*draw+.123*release:.052*plant;
            hip=hip+V{.128*plant-.061*draw,.065*twist,-dip};
            top=top+V{.124*plant+.162*release-.088*draw,.054*lead*(draw-release),
                -dip+(actionTake==2?.083*draw-.057*release:.015*release)};
        } else if(!dead&&style>=0){
            hip=hip+V{.048*thrust,0,-.082*thrust};
            top=top+V{.17*thrust,.05*thrust,-.105*thrust};
        }
        hip.z+=height*.32;
        top.z+=height;
        top.x+=lean;
        ball(hip,{.156*build,.208*build,.135},pants);
        double length=(dead?(fast?chaseLength:limpLength):(fast?runLength:walkLength))/scale;
        for(int s:{-1,1}){
            // During stance the boot travels backwards at ground speed.
            // During swing it rolls off the toe, clears the ground and lands heel first.
            double u=fmod(phase+(s<0?.5:0),1.);
            double stance=dead?(s>0?.52:.44):(fast?.34:.54);
            double v=max(0.,(u-stance)/(1.-stance));
            double lift=sin(PI*v);
            double step=cos(TAU*u-.12);
            double track=length*(stance*.5-u+v*v*(3.-2.*v));
            double drag=dead&&s>0?.47:1.;
            V foot=mix({s*(dead?.182:.127),s*(dead?.153:.108),.094},
                {track-.038-.055*lift*(1-v),s*(dead?.146:.111),.094+lift*drag*(fast?.265:.143)*(1.28-.63*v)},run);
            if(climb)foot=foot+V{vault*(s<0?.39:-.43),vault*.07*s,vault*(s<0?.37:.21)};
            if(melee){
                if(s==1)foot=foot+V{.266*plant,.059*plant,.088*sin(PI*plant)};
                else foot.y-=.034*plant;
            }else if(style>=0)foot.x-=s*.094*thrust;
            leg(hip+V{.055*step*run,.094*s,.014*run*sin(TAU*u)},foot,s,lift*run*drag*(1.1-.85*v));
            V shoulder=top+V{-.058*step*run,s*.212*build,(dead?-.036*s-.021:-.008)+.024*run*sin(TAU*u-.55)};
            if(melee)shoulder=shoulder+V{s*twist,.026*s*plant,(s==lead?.075:-.036)*draw};
            tube(top+V{0,0,.003},shoulder,.085,.088,coat);
            V hand,elbow;
            double swing=-cos(TAU*u-.37)*run;
            if(dead){
                // The injured arm hangs back and its wrist follows the shoulder late.
                double reach=(s>0?.31:.49)+(s>0?.142:.087)*swing+.09*rush;
                hand=shoulder+V{reach,.071*s+.048*limp,(s>0?-.312:-.15)
                    +.115*run*sin(TAU*u-.86)+rush*.198+(fast?.065:0)+.035*breath*s};
                elbow=joint(shoulder,hand,{-.1,.32*s,-1},.309);
            }else{
                hand=shoulder+V{.071+swing*(fast?.329:.272)+(fast?.018:0),s*(.055-.14*max(0.,swing)),
                    (fast?-.423:-.584)+.08*swing*swing+.244*max(swing,0.)-.016*breath};
                if(climb)hand=hand+V{.23*vault,.059*vault*s,.068*vault};
                if(style>=0){
                    if(melee){
                        double arc=(1-2*swingPhase)*(actionTake==1?-1:1)*(1-settle);
                        double chop=actionTake==2?1.:0.;
                        V rest=hand;
                        double ready=ease(0,.16)*(1-ease(.68,1));
                        if(shove){
                            double lag=actionTake==0?0:(s==1?.106:-.085)*(actionTake==1?1:-1);
                            hand=mix(rest,shoulder+V{.203+(.393+lag)*release,-.059*s,-.18+.15*release-chop*.12},ready);
                        }else if(s==lead){
                            // Lead straight, cross-body hook, then a descending blow.
                            double reach=(style==5 || style==0) && actionTake==0?.635:.552;
                            double lateral=actionTake==0 && (style==5 || style==0)?.04:.31;
                            V punch={.165+(reach-.165)*release-.098*draw,
                                lateral*arc*(1-.53*chop)-s*.15*release,
                                -.168+.121*release+chop*(.45*draw-.14*swingPhase)+.07*arc};
                            hand=mix(rest,shoulder+punch,ready);
                            if(style>=3){
                                double ang=(1.40*arc-.17)*(1-.72*chop);
                                V shaft=mix({.1,.2,-1.},V{cos(ang),sin(ang),.10+.48*arc+chop*(1.93*draw-1.42*swingPhase)},ready).unit();
                                V end=hand+shaft*(style==3?.59:style==4?.39:style==7?.72:.245);
                                if(style==7){
                                    rod(hand-shaft*.10,end,.051,fold);
                                    rod(hand+shaft*.28,end,.064,rust);
                                    rod(end-shaft*.055,end,.07,metal);
                                }else{
                                    rod(hand-shaft*.09,end,style==5?.021:.037,metal);
                                    if(style==4)ball(end,{.087,.078,.082},metal);
                                    if(style==3)rod(end,end+V{.027,-.118,-.062},.045,web);
                                    if(style==5)rod(hand,end+V{0,0,.094},.017,metal);
                                }
                                rod(hand-shaft*.094,hand+shaft*.078,.041,web);
                            }
                        }else hand=mix(rest,shoulder+V{.31-.168*release,-.062*s-.07*twist,-.06-.196*release},ready);
                    }else if(gun){
                        hand=top+V{.41+.17*thrust-.036*sin(t0*TAU),s*.052,-.14+.16*thrust};
                        if(s>0){
                            box(hand+V{.13,0,.071},{.285,.085,.089},web);
                            box(hand+V{.13,0,.11},{.274,.079,.029},metal);
                            rod(hand,hand+V{.035,0,.09},.038,black);
                        }
                    }else if(shove){
                        hand=shoulder+V{.21+.415*thrust,.04*s,-.29+.22*thrust};
                    }else if(s>0){
                        double sweep=1.45-2.37*follow;
                        hand=shoulder+V{.155+.42*thrust,.22*cos(PI*t0)-.12,-.31+.21*thrust+.155*sin(t0*TAU)};
                        if(style>=3){
                            V shaft=V{cos(sweep),sin(sweep),.32+.94*cos(PI*t0)}.unit();
                            V end=hand+shaft*(style==3?.59:style==4?.39:.245);
                            rod(hand-shaft*.085,end,style==5?.024:.036,metal);
                            rod(hand-shaft*.093,hand+shaft*.08,.044,rust);
                            if(style==4)ball(end,{.082,.081,.085},metal);
                            if(style==3)rod(end,end+V{.02,-.08,-.045},.042,web);
                            if(style==5)rod(hand,end+V{0,0,.083},.017,metal);
                        }
                    }else hand=shoulder+V{.24,.035,-.236+.16*thrust};
                }
                elbow=joint(shoulder,hand,{-1,.18*s,-.99},.318);
            }
            arm(shoulder,elbow,hand,s,rush);
        }
        jacket(hip,top,V{-.016*sin(2*t),.026*sin(t-.57),-.028*cos(2*t-1.21)}*run);
        V skull=top+V{dead?.177+.024*limp:.062+(fast?.042:0),dead?.082+.022*limp:-.3*side,
            (dead?.126+.031*limp:.211-.047*vault)+.008*breath+.012*run*cos(2*t-.96)};
        tube(top,skull,.108,.076,dead?fold:skin);
        head(skull);
    }
};

#include "wardrobe.hpp"
