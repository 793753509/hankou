#include "people.hpp"
int main(){
    for(int variation=0;variation<3;variation++)
        for(int style:{0,2,3,4,5,7})
            for(int d=0;d<16;d++)
                for(int frame=0;frame<16;frame++){
                    Person actor(168,164,{84,110},d*TAU/16,.92);
                    actor.pose(false,0,style,frame/15.,variation);
                    actor.emit();
                }
}
