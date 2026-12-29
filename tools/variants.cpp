// Render each original resident using exactly the same clips and pivot as bake.cpp.
#include "people.hpp"
#include <cstdlib>
#include <string>
int main(int argc,char **argv){
    if(argc<2)return 1;
    int index=atoi(argv[1]);
    if(index<0||index>=Person::Residents)return 2;
    bool sample=argc>2&&string(argv[2])=="sample";
    for(int d=0;d<Person::directions;d++)for(int f=0;f<Person::poses+10;f++){
        bool fall=f>=Person::poses;
        if(sample&&(d%2!=0||(f!=0&&f!=Person::walk+4&&f!=Person::jog+11&&f!=Person::poses+9)))continue;
        int size=fall?112:80;
        Person actor(size,size,fall?V{56,78}:V{40,60},d*TAU/Person::directions,.92);
        actor.resident=Person::Resident(index);
        if(fall)actor.pose(true,0,6,(f-Person::poses)/9.);
        else actor.pose(true,f);
        actor.emit();
    }
}
