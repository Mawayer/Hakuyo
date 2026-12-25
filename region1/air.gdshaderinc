// The Dusk Coast's light and air, one copy for the sky, the ground, the scenery and the lamps.
// All colours are what the screen shows: nothing here is lit by the engine.

const vec3 SUN=vec3(.387,.735,-.557); // toward the light; tools/coast/island/build.py casts the shadows along the same line
const vec3 LOW_SUN=vec3(.563,.155,-.811); // where the sky paints it: the same bearing, down by the horizon
const vec3 LIT=vec3(1.05,.98,.90);
const vec3 SHADE=vec3(.52,.51,.71);
const vec3 LAMP=vec3(1.,.56,.22);

// The sky without its clouds, by how high one looks; below the horizon it is the mist over the sea.
vec3 air(float y){
 vec3 c=mix(vec3(.500,.445,.620),vec3(.985,.650,.545),smoothstep(-.045,.03,y));
 c=mix(c,vec3(.790,.520,.640),smoothstep(.03,.19,y));
 c=mix(c,vec3(.395,.360,.620),smoothstep(.15,.50,y));
 return mix(c,vec3(.150,.185,.420),smoothstep(.45,1.,y));
}

// How much of the air lies before something d metres from him. Over the shoulder it closes at `reach`.
float mist(float d,float reach,bool ots){
 if(!ots)return .10*smoothstep(8.,18.,d);
 float t=smoothstep(8.,reach,d);
 return t*(.16+.80*t);
}

// Far things stand before the sky as violet shapes, a little darker than the air behind them.
vec3 far_tone(float y){return mix(air(clamp(y,-.12,.5)),vec3(.440,.395,.585),.42);}
