#include "traffic.hpp"
#include "people.hpp"
int main(){
    printf("%d %d %d %d %d %g %g %g %g\n",Person::directions,Person::idleCount,Person::cycle,
        Person::specialCount,Person::settleCount,Person::walkLength,Person::runLength,Person::limpLength,Person::chaseLength);
    for(int j=0;j<2;j++){
        Traffic car(176,140,{68,59},j*PI,.827,j?V{3.56,.76,0}:V{0,.775,0});
        car.sedan(j);car.emit();
    }
    for(int j=0;j<2;j++){
        Traffic bike(108,100,{36,58},j*PI,.94,j?V{1.658,.27,0}:V{0,.235,0});
        bike.scooter(j);bike.emit();
    }
    for(int infected=0;infected<2;infected++)
        for(int d=0;d<Person::directions;d++)for(int f=0;f<Person::poses;f++){
            // Formerly drawn at 0.46 of double resolution. Bake that
            // proportion into the model and leave the foot on a whole pixel.
            Person actor(80,80,{40,60},d*TAU/Person::directions,.92);
            actor.pose(infected,f);actor.emit();
        }

    for(int style=0;style<7;style++)
        for(int d=0;d<Person::directions;d++)for(int f=0;f<10;f++){
            Person actor(112,112,{56,78},d*TAU/Person::directions,.92);
            actor.pose(style==6,0,style,double(f)/9);
            actor.emit();
        }
}
