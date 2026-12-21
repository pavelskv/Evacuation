// Coordinates in metres from the centre of the back wall.
vec2 fixture(vec2 p){
	return abs(vec2(mod(p.x+.625+1.267,2.534)-1.267,abs(p.y-2.9)-1.264));
}
float joints(vec2 p, float width){
	vec2 d = abs(fract(p+.5)-.5);
	vec2 aa=clamp(fwidth(p)*.52,vec2(.0008),vec2(.5));
	vec2 lines = (1.-smoothstep(vec2(width)-aa,vec2(width)+aa,d))*min(vec2(1.),vec2(width)/aa);
	return max(lines.x,lines.y);
}
float insert_tile(vec2 p){
	vec2 d=abs(vec2(mod(p.x+2.4,4.8)-2.4,p.y-3.764));
	return step(d.x,1.2)*step(d.y,.9)*(1.-step(d.x,.6)*step(d.y,.3));
}

