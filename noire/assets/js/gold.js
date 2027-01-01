// Płynne złoto: bryła liczona w shaderze (raymarching), bez bibliotek 3D.
// Renderuje się tylko wtedy, gdy jest na ekranie. Na słabszym sprzęcie sama
// obniża rozdzielczość, a jeśli to nie wystarcza, zostaje nieruchomym kadrem.

const VERT = 'attribute vec2 p;void main(){gl_Position=vec4(p,0.,1.);}';

const FRAG = `
precision highp float;
uniform vec2 R; uniform float T,S,K; uniform vec2 M;

mat2 rot(float a){float c=cos(a),s=sin(a);return mat2(c,-s,s,c);}
float smin(float a,float b,float k){float h=clamp(.5+.5*(b-a)/k,0.,1.);return mix(b,a,h)-k*h*(1.-h);}

// Skręcona wstęga o zmiennej grubości z jedną odrywającą się kroplą
float map(vec3 p){
  p.xy*=rot(.35+S*1.3);
  p.xz*=rot(T*.16+M.x*.5+S*2.2);
  p.yz*=rot(.55+M.y*.35);
  p+=.13*sin(p.yzx*2.3+vec3(T*.5,T*.37,T*.43));
  float a=atan(p.y,p.x);
  vec2 q=vec2(length(p.xy)-.74,p.z);
  q*=rot(a*1.5+T*.22);
  float w=.30+.10*sin(a*2.+T*.45)+K*.03;
  vec2 d=abs(q)-vec2(w,.045);
  float ribbon=length(max(d,0.))+min(max(d.x,d.y),0.)-.085;
  vec3 c=p-vec3(.25*sin(T*.3),.12+.2*cos(T*.24),.1*sin(T*.4));
  float drop=length(c*vec3(1.,.86,1.))-.25;
  return smin(ribbon,drop,.34)*.62;
}
vec3 nrm(vec3 p){vec2 e=vec2(.0022,-.0022);
  return normalize(e.xyy*map(p+e.xyy)+e.yyx*map(p+e.yyx)+e.yxy*map(p+e.yxy)+e.xxx*map(p+e.xxx));}

// Studio fotograficzne: ciemne tło, duży softbox u góry, wąskie lampy z boków
vec3 env(vec3 d){
  float y=d.y*.5+.5;
  vec3 c=mix(vec3(.055,.036,.026),vec3(.40,.30,.22),smoothstep(.05,.95,y));
  c+=vec3(1.35,1.16,.92)*smoothstep(.50,.92,d.y+.22*sin(d.x*2.5));
  c+=vec3(1.15,.93,.68)*smoothstep(.14,.0,abs(d.x-.62+.25*d.y))*smoothstep(-.7,.2,d.y);
  c+=vec3(.62,.46,.30)*smoothstep(.20,.0,abs(d.x+.70-.2*d.y))*smoothstep(-.9,.1,d.y);
  c+=vec3(.50,.37,.26)*smoothstep(.16,.0,abs(d.y+.36))*.7;
  return c;
}
void main(){
  vec2 uv=(gl_FragCoord.xy*2.-R)/R.y;
  vec3 ro=vec3(0.,0.,4.3),rd=normalize(vec3(uv,-3.15));
  float t=2.7,edge=1.,px=2./R.y/3.15;bool hit=false;
  for(int i=0;i<64;i++){
    float d=map(ro+rd*t);
    edge=min(edge,max(d,0.)/(px*t));
    if(d<.0012){hit=true;break;}
    t+=d; if(t>6.)break;
  }
  if(!hit&&edge>1.){gl_FragColor=vec4(0.);return;}
  vec3 p=ro+rd*t,n=nrm(p),r=reflect(rd,n);
  float f=pow(1.-max(dot(n,-rd),0.),4.);
  vec3 tint=mix(vec3(.94,.80,.66),vec3(1.,.95,.88),f);
  vec3 c=env(r)*tint;
  c+=.22*env(reflect(r,n.yzx))*tint*.5;
  float ao=clamp(map(p+n*.16)/.1,0.,1.);
  c*=mix(.42,1.,ao);
  float lum=dot(c,vec3(.3,.59,.11));
  c*=(1.+lum*.42)/(1.+lum);
  c=mix(c,vec3(1.,.96,.89)*lum*.8,smoothstep(.45,1.3,lum)*.55);
  c=pow(c,vec3(.8));
  float al=hit?1.:1.-edge;
  gl_FragColor=vec4(c*al,al);
}`;

export function mountGold(canvas, { still = false } = {}) {
  const opts = { alpha: true, premultipliedAlpha: true, antialias: false, powerPreference: 'low-power' };
  let gl = canvas.getContext('webgl', { ...opts, failIfMajorPerformanceCaveat: true });
  // Brak akceleracji graficznej: jeden kadr zamiast animacji, żeby nie obciążać procesora
  if (!gl) { still = true; gl = canvas.getContext('webgl', opts); }
  if (!gl) return;
  const info = gl.getExtension('WEBGL_debug_renderer_info');
  if (info && /swiftshader|llvmpipe|software|basic render/i.test(gl.getParameter(info.UNMASKED_RENDERER_WEBGL))) still = true;
  const make = (type, src) => { const s = gl.createShader(type); gl.shaderSource(s, src); gl.compileShader(s); return s; };
  const prog = gl.createProgram();
  gl.attachShader(prog, make(gl.VERTEX_SHADER, VERT));
  gl.attachShader(prog, make(gl.FRAGMENT_SHADER, FRAG));
  gl.linkProgram(prog);
  if (!gl.getProgramParameter(prog, gl.LINK_STATUS)) return;
  gl.useProgram(prog);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  const loc = gl.getAttribLocation(prog, 'p');
  gl.enableVertexAttribArray(loc);
  gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
  const u = Object.fromEntries(['R', 'T', 'S', 'K', 'M'].map((k) => [k, gl.getUniformLocation(prog, k)]));

  let quality = Math.min(devicePixelRatio || 1, 1.5), size = 0, visible = false, raf = 0;
  let last = 0, slow = 0, mx = 0, my = 0, tx = 0, ty = 0, scroll = 0, prevY = scrollY, kick = 0, clock = 7;

  const resize = () => {
    const s = Math.min(Math.round(canvas.clientWidth * quality), 900);
    if (s && s !== size) { size = s; canvas.width = canvas.height = s; gl.viewport(0, 0, s, s); }
  };
  const draw = () => {
    const box = canvas.getBoundingClientRect();
    scroll = 1 - (box.top + box.height / 2) / innerHeight;
    mx += (tx - mx) * 0.05; my += (ty - my) * 0.05;
    kick += (Math.min(Math.abs(scrollY - prevY) / 40, 1.6) - kick) * 0.06; prevY = scrollY;
    gl.uniform2f(u.R, size, size);
    gl.uniform1f(u.T, clock);
    gl.uniform1f(u.S, canvas.dataset.gold === 'poem' ? +(canvas.dataset.progress || 0) : scroll * 0.35);
    gl.uniform1f(u.K, kick);
    gl.uniform2f(u.M, mx, my);
    gl.drawArrays(gl.TRIANGLES, 0, 3);
  };
  const loop = (now) => {
    raf = 0;
    if (!visible || document.hidden) return;
    const dt = now - last;
    if (dt > 15) {
      if (last && dt < 1000) {
        clock += Math.min(dt, 50) / 1000;
        slow = dt > 30 ? slow + 1 : Math.max(0, slow - 1);
        if (slow > 14) {
          slow = 0;
          if (quality > 0.5) { quality *= 0.68; resize(); } else { draw(); return; }
        }
      }
      last = now;
      draw();
    }
    raf = requestAnimationFrame(loop);
  };
  const wake = () => { if (!raf && visible && !document.hidden) { last = 0; raf = requestAnimationFrame(loop); } };

  resize();
  draw();
  canvas.classList.add('is-live');
  new ResizeObserver(() => { resize(); draw(); }).observe(canvas);
  if (still) return;
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; wake(); }, { rootMargin: '60px' }).observe(canvas);
  document.addEventListener('visibilitychange', wake);
  addEventListener('pointermove', (e) => { tx = e.clientX / innerWidth * 2 - 1; ty = e.clientY / innerHeight * 2 - 1; }, { passive: true });
}
