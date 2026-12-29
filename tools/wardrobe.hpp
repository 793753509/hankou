#pragma once
// Six Hankou residents before the outbreak. Alter the skeleton and attach
// each garment to joints in model space, including its reverse and side views.
inline void Person::uniform(){
    switch(resident){
    case Porter: // river porter, broad frame and a striped singlet
        build=1.21; height=.074; lean=.061;
        coat=0xb9b69e;fold=0x1e4265;light=0xaf4035;skin=0x988772;hair=0x66685c;
        pants=0x32445a;seam=0x232c38;break;
    case Medic: // old-town clinic, white overcoat and green scrubs
        build=.88; height=-.073; lean=-.015;
        coat=0xdad7c3;fold=0x828e91;light=0x387870;skin=0xb7b69c;hair=0x533531;
        pants=0x395d58;seam=0x293938;break;
    case Courier: // takeaway courier, helmet and insulated delivery box
        build=.95; height=.015; lean=.084;
        coat=0x1b404b;fold=0x202832;light=0xf2ae36;skin=0x899278;hair=0x191c21;
        pants=0x272f3f;seam=0x18262b;break;
    case Cook: // breakfast stall, kerchief, apron and rubber boots
        build=1.24; height=-.092; lean=-.011;
        coat=0x9f3930;fold=0x572127;light=0xc49869;skin=0xa1967b;hair=0x362a29;
        pants=0x564537;seam=0x372e29;break;
    case Dancer: // street performer, fitted red jacket, flared skirt and sash
        build=.87; height=.012; lean=-.038;
        coat=0xa02732;fold=0x501f32;light=0xd59653;skin=0xaeb297;hair=0x23222a;
        pants=0x322b34;seam=0x1a2430;break;
    case Guard: // ferry sentry, peaked cap and navy service jacket
        build=1.04; height=.126; lean=-.049;
        coat=0x355876;fold=0x172438;light=0xa5b9bc;skin=0x879989;hair=0x34312c;
        pants=0x27384b;seam=0x192735;break;
    default:break;
    }
}

inline void Person::haircut(V o){
    auto spot=[&](V p,V size,M material){ball(o+p,size,material,12);};
    if(resident==Porter){
        // Thinning crown, white sideburns and coarse beard.
        spot({-.059,0,.022},{.092,.124,.104},hair);
        spot({.008,0,.091},{.122,.119,.085},0xb79a7a);
        spot({.01,.036,.166},{.058,.047,.014},blood);
        for(int s:{-1,1}){
            tube(o+V{-.052,.098*s,.068},o+V{.033,.10*s,-.087},.043,.019,0x969783);
            tube(o+V{.045,.076*s,-.077},o+V{.102,.028*s,-.168},.041,.027,0x494437);
        }
        return;
    }
    spot({-.056,0,.04},{.112,.125,.119},hair);
    spot({-.005,0,.096},{.132,.127,.082},hair);
    if(resident==Medic){
        spot({-.122,-.008,.193},{.096,.098,.098},hair);
        tube(o+V{-.13,0,.111},o+V{-.095,0,.164},.083,.064,light);
        for(int s:{-1,1}){
            tube(o+V{.058,.069*s,.13},o+V{.076,.114*s,-.078},.047,.009,hair);
            rod(o+V{.01,.11*s,-.02},o+V{.136,.077*s,-.083},.009,coat);
        }
        // Mask sagging below the mouth, stained along the torn edge.
        spot({.118,0,-.118},{.065,.111,.062},M{0x70aca6});
        spot({.179,-.04,-.097},{.018,.038,.027},rust);
    }else if(resident==Courier){
        spot({-.018,0,.076},{.17,.157,.164},light);
        spot({.119,0,.075},{.111,.164,.033},fold);
        for(int s:{-1,1}){
            spot({-.04,.123*s,-.014},{.087,.047,.079},light);
            spot({-.016,.163*s,.02},{.044,.017,.046},fold);
            rod(o+V{.01,.127*s,-.046},o+V{.1,.047*s,-.139},.018,web);
        }
        box(o+V{-.16,0,.114},{.044,.169,.041},0xdad6b7);
    }else if(resident==Cook){
        spot({-.03,0,.102},{.159,.147,.116},0xd6c8a9);
        panel(o+V{-.026,0,.027},o+V{-.024,0,.086},{.169,.142},{.165,.155},0xa79b7c);
        spot({-.185,.078,.078},{.056,.067,.061},0xd8c9a5);
        for(int s:{-1,1}){
            tube(o+V{-.186,.078,.082},o+V{-.244,.094+.072*s,-.041},.052,.019,0xbaad91);
            rod(o+V{.159,.008*s,-.061},o+V{.112,.084*s,-.079},.023,hair);
        }
    }else if(resident==Dancer){
        // Wind-swept ponytail and side comb.
        spot({-.153,.014,.141},{.091,.092,.093},coat);
        tube(o+V{-.14,.025,.166},o+V{-.306,.152,.115},.064,.086,hair);
        tube(o+V{-.306,.152,.115},o+V{-.436,.258,-.189},.086,.042,hair);
        tube(o+V{-.174,.094,.158},o+V{-.343,.32,-.042},.031,.013,0xc3774e);
        for(int s:{-1,1})
            tube(o+V{.025,.093*s,.088},o+V{.087,.121*s,-.158},.056,.013,hair);
        spot({.009,.117,.132},{.063,.042,.059},light);
    }else{
        // Broad, flat-crowned cap with raised badge and projecting visor.
        panel(o+V{-.008,0,.049},o+V{-.016,0,.142},{.148,.135},{.192,.177},fold);
        panel(o+V{-.016,0,.142},o+V{-.016,0,.193},{.193,.179},{.158,.164},coat);
        spot({.124,0,.053},{.122,.153,.023},black);
        panel(o+V{-.012,0,.076},o+V{-.012,0,.098},{.168,.152},{.177,.161},light);
        box(o+V{.167,0,.125},{.034,.056,.062},metal);
    }
}

inline void Person::sleeve(V shoulder,V elbow,V wrist,int s){
    V up=elbow-shoulder,lower=wrist-elbow;
    double b=build;
    bool bare=resident==Porter, full=resident==Guard||resident==Courier||resident==Medic;
    M cloth=bare?skin:coat;
    ball(shoulder,V{.103,.096,.105}*b,cloth);
    tube(shoulder,elbow,.095*b,.066*b,cloth);
    ball(elbow,V{.072,.071,.068}*b,full?fold:skin);
    tube(elbow,wrist,.069*b,.04,skin);
    if(full){
        double part=s>0?.39:.82;
        tube(elbow,elbow+lower*part,.087*b,.068*b,coat);
        tube(elbow+lower*(part-.15),elbow+lower*part,.087*b,.075*b,fold);
        tube(shoulder+up*.18,shoulder+up*.46,.099*b,.09*b,light);
        if(resident==Guard)box(shoulder+V{0,0,.095},{.12,.11,.046},fold);
    }else if(!bare){
        tube(shoulder+up*.39,shoulder+up*.62,.107*b,.092*b,resident==Cook?light:fold);
        tube(shoulder+up*.62,elbow,.082*b,.064*b,skin);
    }
    tube(elbow+lower*.47,elbow+lower*.61,.067*b,.056*b,blood);
    if(s>0){
        V rip=shoulder+up*.54;
        tube(rip,rip+up*.16,.089*b,.085*b,rust);
        for(int i=0;i<3;i++){
            V edge=rip+V{.046*(i-1),.062*b,-.009};
            tube(edge,edge+V{0,0,-.124+.024*i},.022,.007,i==1?blood:cloth);
        }
    }
}

inline void Person::workwear(V hip,V top,V sway){
    V delta=top-hip,waist=hip+delta*.3,chest=hip+delta*.79;
    double b=build;
    auto ring=[&](double u,double v,double radius,M color){
        panel(hip+delta*u,hip+delta*v,V{.167,.235}*radius*b,V{.17,.235}*radius*b,color);
    };
    V low=V{.164,.222}*b,mid=V{.153,.202}*b,high=V{.174,.234}*b;
    panel(hip,waist,low,mid,coat);
    panel(waist,chest,mid,high,coat);
    panel(chest,top+V{0,0,.052},high,V{.141,.21}*b,coat);
    ring(.015,.106,1,fold);
    if(resident==Porter){
        for(int j=0;j<4;j++)ring(.1+j*.21,.205+j*.21,1.03,fold);
        ball(top+V{.052,0,.053},{.176,.224,.079},light);
        tube(top+V{-.024,.093,.062},chest+V{-.296,.086,.059}+sway,.076,.036,light);
        tube(chest+V{-.293,.086,.059}+sway,chest+V{-.291,.177,-.162}+sway,.047,.02,fold);
    }else if(resident==Medic){
        panel(hip,hip+V{-.011,0,-.264}+sway,low,{.213,.237},coat);
        for(int s:{-1,1}){
            box(hip+V{.103,.122*s,-.084},{.103,.119,.154},fold);
            tube(top+V{.09,.126*s,.067},waist+V{.162,.023*s,.004},.078,.026,coat);
        }
        line({hip+V{.145,0,-.153},waist+V{.149,0,0},chest+V{.142,0,0},top+V{.118,0,.039}},.051,light);
        ring(.22,.285,1.01,fold);
        box(chest+V{.122,-.115,.013},{.055,.088,.068},0x2b7775);
    }else if(resident==Courier){
        ring(.16,.265,1.04,light);
        V bag=hip+delta*.61+V{-.296,0,0}+sway;
        box(bag,{.318,.476,.481},fold);
        box(bag+V{-.011,0,-.015},{.326,.462,.409},light);
        box(bag+V{0,0,.211},{.358,.499,.077},light);
        box(bag+V{-.182,0,-.045},{.022,.466,.085},coat);
        box(bag+V{-.182,0,.082},{.023,.208,.084},0xffdc87);
        box(bag+V{-.184,0,.197},{.028,.476,.039},fold);
        box(bag+V{0,0,.247},{.29,.415,.022},0xbc7526);
        box(bag+V{0,0,.255},{.242,.366,.026},light);
        for(int s:{-1,1}){
            box(bag+V{-.186,.159*s,-.037},{.018,.038,.34},fold);
            box(bag+V{0,.237*s,.063},{.316,.018,.079},light);
            box(bag+V{0,.231*s,-.065},{.249,.054,.174},0x275063);
            box(bag+V{0,.254*s,-.011},{.245,.023,.032},0x79aca3);
            box(bag+V{.067*s,0,.267},{.032,.449,.026},fold);
            line({top+V{-.11,.148*s,.047},top+V{.091,.133*s,.069},waist+V{.104,.137*s,.003}},.031,web);
        }
    }else if(resident==Cook){
        // Kneelength bib tied behind, looped towel at the hip.
        panel(hip,hip+V{-.03,0,-.316}+sway,low,{.25,.321},fold);
        ring(.14,.26,1.05,light);
        line({top+V{.109,-.114,.04},top+V{-.099,-.116,.061},
              top+V{-.113,.128,.062},top+V{.109,.114,.04}},.028,light);
        face(chest+V{.211,-.169,.037},chest+V{.211,.169,.037},
             hip+V{.251,.231,-.32}+sway,hip+V{.251,-.231,-.32}+sway,light);
        box(hip+V{.239,-.005,-.14},{.068,.329,.119},0x8b6646);
        box(hip+V{-.091,.266,-.118}+sway,{.152,.077,.352},0xc6bda8);
    }else if(resident==Dancer){
        V hem=hip+V{-.044,0,-.325}+sway;
        panel(hip,hem,low,{.293,.346},coat);
        panel(hem,hem+V{0,0,.06},{.296,.35},{.284,.336},fold);
        ring(.13,.31,1,fold);
        ring(.21,.26,1.04,light);
        for(int s:{-1,1})
            line({top+V{.076,.098*s,.051},chest+V{.153,.062*s,0},waist+V{.149,0,0}},.022,light);
        for(int i=0;i<12;i++){
            double a=TAU*i/12;
            V p=hem+V{.288*cos(a),.339*sin(a),.026};
            tube(p,p+V{0,0,-.082+.039*sin(i*4.)},.039,.009,i%3?fold:coat);
        }
    }else{
        ring(.22,.37,1.04,web);
        box(waist+V{.188,0,.004},{.048,.123,.067},metal);
        box(waist+V{-.065,-.232,0},{.162,.109,.197},web);
        for(int s:{-1,1}){
            box(chest+V{.141,.108*s,-.032},{.071,.138,.108},fold);
            box(chest+V{.186,.108*s,-.009},{.034,.122,.032},light);
        }
        line({waist+V{.145,.132,0},chest+V{.183,-.068,0},top+V{.086,-.155,.066},
              top+V{-.102,-.149,.071},chest+V{-.186,-.055,0},waist+V{-.135,.141,0}},.036,web);
        box(chest+V{-.014,.246,-.079},{.112,.092,.168},web);
        rod(chest+V{-.044,.248,-.042},chest+V{-.044,.248,.181},.016,black);
    }
    // Shared damage language ties the different outfits to the same enemy.
    ball(top+V{.109,.028,.04},{.091,.114,.082},blood);
    for(int i=0;i<12;i++){
        V p=chest+V{.166*b,.062+.043*sin(9.6*i),.059-.018*i};
        ball(p,{.037,.044,.055},i%3?blood:rust,8);
    }
    for(int i=0;i<3;i++){
        V p=chest+V{-.173*b,-.124*b,.063-.055*i};
        rod(p,p+V{0,.229*b,-.168},.021,rust);
    }
}
