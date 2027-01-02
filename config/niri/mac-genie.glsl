float NARROW_PHASE=0.65;
float TARGET_X = 0.5;
const float PI=3.14159265358979323846;

vec4 close_color(vec3 coords_geo,vec3 size_geo){
  // coords_geo is already normalized to [0,1] over the window geometry
  // (y=1 is the bottom), and the shader runs over the whole screen.
  if(coords_geo.x<0.0||coords_geo.x>1.0||coords_geo.y<0.0||coords_geo.y>1.0){
    return vec4(0.0);
  }
  TARGET_X=0.05+niri_random_seed*0.9;
  float p = niri_clamped_progress;
  float narrow_p = clamp(p/NARROW_PHASE,0.0,1.0);
  float slide_p = clamp((p-NARROW_PHASE)/(1.0-NARROW_PHASE),0.0,1.0);
  float y = 1.0 - coords_geo.y; // 0 at bottom, 1 at top

  float left_max = narrow_p*TARGET_X;
  float right_min = 1.0-narrow_p*(1.0-TARGET_X)+0.02;

  float left_d = left_max*0.5;
  float left = left_d*sin(PI*y+PI*0.5)+left_d;

  float right_d = (right_min+1.0)*0.5;
  float right_a = 1.0-right_d;
  float right = right_a*sin(PI*y-PI*0.5)+right_d;

  if(coords_geo.x<left||coords_geo.x>right){
    return vec4(0.0);
  }

  float src_y = y+slide_p;
  if(src_y>1.0){
    return vec4(0.0);
  }

  float span = max(right-left,0.0001);
  float src_x = (coords_geo.x-left)/span;
  vec2 src_geo = vec2(src_x,1.0-src_y);

  // niri provides the texture and the geometry->texture transform.
  vec3 coords_tex = niri_geo_to_tex*vec3(src_geo,1.0);
  return texture2D(niri_tex,coords_tex.st);
}
vec4 open_color(vec3 coords_geo,vec3 size_geo){
  // coords_geo is already normalized to [0,1] over the window geometry
  // (y=1 is the bottom), and the shader runs over the whole screen.
  if(coords_geo.x<0.0||coords_geo.x>1.0||coords_geo.y<0.0||coords_geo.y>1.0){
    return vec4(0.0);
  }
  NARROW_PHASE=1.0-NARROW_PHASE;
  TARGET_X=niri_random_seed;
  float p = 1.0-niri_clamped_progress;
  float narrow_p = clamp(p/NARROW_PHASE,0.0,1.0);
  float slide_p = clamp((p-NARROW_PHASE)/(1.0-NARROW_PHASE),0.0,1.0);
  float y = 1.0 - coords_geo.y; // 0 at bottom, 1 at top

  float left_max = narrow_p*TARGET_X;
  float right_min = 1.0-narrow_p*(1.0-TARGET_X)+0.02;

  float left_d = left_max*0.5;
  float left = left_d*sin(PI*y+PI*0.5)+left_d;

  float right_d = (right_min+1.0)*0.5;
  float right_a = 1.0-right_d;
  float right = right_a*sin(PI*y-PI*0.5)+right_d;

  if(coords_geo.x<left||coords_geo.x>right){
    return vec4(0.0);
  }

  float src_y = y+slide_p;
  if(src_y>1.0){
    return vec4(0.0);
  }

  float span = max(right-left,0.0001);
  float src_x = (coords_geo.x-left)/span;
  vec2 src_geo = vec2(src_x,1.0-src_y);

  // niri provides the texture and the geometry->texture transform.
  vec3 coords_tex = niri_geo_to_tex*vec3(src_geo,1.0);
  return texture2D(niri_tex,coords_tex.st);
}
