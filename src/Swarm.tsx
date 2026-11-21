import { useEffect, useMemo, useRef } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import * as THREE from 'three';
import { TITLE, WAVE_DELAY, WAVE_SPEED, type FieldInput } from './input';
import { createSeeds, random, sampleFigure, PARTICLE_COUNT } from './seeds';
import { createSimulation, seedTexture } from './simulation';
import { createTitleFigure } from './domains/title';
import { voidPoint } from './domains/void';
import { shrinePoint } from './domains/shrine';
import { gardenPoint } from './domains/garden';
import { FingerTrail } from './trail';
import evolve from './field.glsl?raw';
import vertex from './energy.vert.glsl?raw';
import fragment from './energy.frag.glsl?raw';
import backdrop from './backdrop.frag.glsl?raw';

export type CameraView = { video: HTMLVideoElement | null; show: boolean };

const backdropVertex = /* glsl */ `
  precision highp float;
  in vec3 position;
  out vec2 vPoint;
  void main() {
    vPoint = position.xy;
    gl_Position = vec4(position.xy, 0., 1.);
  }
`;

export default function Swarm({input, camera}: {input: React.RefObject<FieldInput>; camera: React.RefObject<CameraView>}) {
  const gl = useThree(state => state.gl);
  const state = useRef({time:0, ring:0, source:'', aspect:0, hasTips:false, figure:0, mix:0, wave:0, flash:0, dim:0, video:null as HTMLVideoElement | null});
  const reduced = useMemo(() => matchMedia('(prefers-reduced-motion: reduce)'), []);
  const field = useMemo(() => {
    const seed = createSeeds();
    const sim = createSimulation(gl, evolve, seed.position, seed.velocity);
    // Figure 1 is the title; 2, 3 and 4 are the domains.
    const figures = [
      seedTexture(createTitleFigure(random(0xdec25))),
      seedTexture(sampleFigure(voidPoint, 0xec11b5e)),
      seedTexture(sampleFigure(shrinePoint, 0x3a9da1a)),
      seedTexture(sampleFigure(gardenPoint, 0xc0221d0)),
    ];
    const u = sim.uniforms;
    const trail = new FingerTrail();
    const fingers = Array.from({length:5}, () => new THREE.Vector4());
    u.uFigureMap.value = figures[0];
    u.uPreviousMap = {value: figures[0]};
    u.uPalette = {value: TITLE};
    u.uPreviousPalette = {value: TITLE};
    u.uPaletteMix = {value: 1};
    u.uTrail = {value:trail.points};
    u.uFingers = {value:fingers};
    u.uHasTips = {value:0};
    const geom = new THREE.InstancedBufferGeometry();
    geom.setAttribute('position', new THREE.Float32BufferAttribute([-1,-1,0, 1,-1,0, 1,1,0, -1,1,0], 3));
    geom.setIndex([0,1,2, 0,2,3]);
    geom.instanceCount = PARTICLE_COUNT;
    const material = new THREE.RawShaderMaterial({
      vertexShader:vertex, fragmentShader:fragment, glslVersion:THREE.GLSL3,
      uniforms:{ ...u, uPos:{value:sim.positions()}, uVel:{value:sim.velocities()}, uDevice:{value:new THREE.Vector2()} },
      blending:THREE.AdditiveBlending, depthTest:false, depthWrite:false, transparent:true, toneMapped:false,
    });

    const blank = new THREE.DataTexture(new Uint8Array(4), 1, 1);
    blank.needsUpdate = true;
    const skyGeom = new THREE.BufferGeometry();
    skyGeom.setAttribute('position', new THREE.Float32BufferAttribute([-1,-1,0, 3,-1,0, -1,3,0], 3));
    const sky = new THREE.RawShaderMaterial({
      vertexShader:backdropVertex, fragmentShader:backdrop, glslVersion:THREE.GLSL3,
      uniforms:{
        uVideo:{value:blank as THREE.Texture}, uOrigin:u.uOrigin, uPointer:u.uPointer, uAspect:u.uAspect, uTime:u.uTime,
        uDomain:{value:1}, uMix:{value:0}, uWave:{value:0}, uFlash:{value:0}, uDim:{value:0}, uVideoOn:{value:0}, uVideoAspect:{value:4/3},
      },
      depthTest:false, depthWrite:false, toneMapped:false,
    });
    return {sim,figures,geom,material,trail,fingers,blank,skyGeom,sky,videoTexture:null as THREE.VideoTexture | null};
  }, [gl]);
  useEffect(() => () => {
    field.sim.dispose();
    field.figures.forEach(map => map.dispose());
    field.geom.dispose();
    field.material.dispose();
    field.blank.dispose();
    field.skyGeom.dispose();
    field.sky.dispose();
    field.videoTexture?.dispose();
  }, [field]);

  useFrame(({size}, elapsed) => {
    const s = state.current, pose = input.current, u = field.sim.uniforms, sky = field.sky.uniforms;
    const frame = Math.min(.10, elapsed);
    const dt = frame * (reduced.matches ? .58 : 1);
    if (dt <= 0) return;
    const aspect = size.width / Math.max(1,size.height);
    const halfWidth = Math.max(1,aspect), halfHeight = Math.max(1,1/aspect);
    const source = pose.tips ? 'hand' : pose.strength ? 'pointer' : 'preview';
    const reset = source !== s.source || aspect !== s.aspect;
    s.source = source; s.aspect = aspect;
    const pointer = u.uPointer.value as THREE.Vector2;
    if (reset) pointer.set(pose.x,pose.y);
    const lag = 1-Math.exp(-32*dt);
    const dx = (pose.x-pointer.x) * lag;
    const dy = (pose.y-pointer.y) * lag;
    pointer.x += dx; pointer.y += dy;
    const motion = u.uMotion.value as THREE.Vector2;
    motion.set(2*halfWidth*dx/dt, -2*halfHeight*dy/dt).clampLength(0,6);
    field.trail.update(pointer.x,pointer.y,aspect,reset);
    const tips = pose.tips;
    u.uHasTips.value = tips?.length === 5 ? 1 : 0;
    if (tips?.length === 5) {
      field.fingers.forEach((finger,i) => {
        const x = (tips[i].x*2-1)*halfWidth, y = (1-tips[i].y*2)*halfHeight;
        const start = reset || !s.hasTips;
        const moveX = start ? 0 : (x-finger.x)*lag;
        const moveY = start ? 0 : (y-finger.y)*lag;
        finger.set(start ? x : finger.x+moveX, start ? y : finger.y+moveY,
          THREE.MathUtils.clamp(moveX/dt,-4,4), THREE.MathUtils.clamp(moveY/dt,-4,4));
      });
    }
    s.hasTips = !!u.uHasTips.value;

    const figure = pose.figure;
    if (figure !== s.figure) {
      if (figure > 0) {
        u.uPreviousMap.value = u.uFigureMap.value;
        u.uPreviousPalette.value = u.uPalette.value;
        u.uFigureMap.value = field.figures[figure - 1];
        u.uPalette.value = figure;
        u.uPaletteMix.value = 0;
        u.uBuild.value = 0;
        if (figure > TITLE) {
          // The shell leaves from wherever the hand is at this moment.
          (u.uOrigin.value as THREE.Vector2).set((pointer.x*2-1)*halfWidth, (1-pointer.y*2)*halfHeight);
          sky.uDomain.value = figure - TITLE;
          s.wave = 0;
        }
      }
      s.figure = figure;
    }
    u.uFigure.value = figure;
    u.uPaletteMix.value = Math.min(1, u.uPaletteMix.value + dt * 2.8);
    const open = figure > TITLE;
    const steps = Math.min(5,Math.ceil(dt/(1/55)));
    const step = dt / steps;
    const engage = !figure && pose.gesture === 'open' ? 1 : 0;
    if (figure > 0) s.ring = engage;
    for (let j=0; j<steps; j++) {
      if (figure > 0) u.uBuild.value = Math.min(600, u.uBuild.value + step);
      if (open) s.wave = WAVE_SPEED * Math.max(0, u.uBuild.value - WAVE_DELAY);
      s.ring = THREE.MathUtils.damp(s.ring, engage, 3.4, step);
      s.time += step;
      u.uDt.value = step;
      u.uTime.value = s.time;
      u.uAspect.value = aspect;
      u.uRing.value = s.ring;
      u.uWave.value = s.wave;
      u.uOpenness.value = pose.openness;
      field.sim.step();
    }
    field.material.uniforms.uPos.value = field.sim.positions();
    field.material.uniforms.uVel.value = field.sim.velocities();
    gl.getDrawingBufferSize(field.material.uniforms.uDevice.value);

    // The backdrop: this world dims while the title is written, then the domain's sky spreads behind the shell.
    const since = u.uBuild.value - WAVE_DELAY;
    s.mix = open ? 1 : THREE.MathUtils.damp(s.mix, 0, 3.5, dt);
    s.dim = THREE.MathUtils.damp(s.dim, figure === TITLE ? 1 : 0, 6, dt);
    s.flash = open
      ? since < 0 ? .30 * (1 + since / WAVE_DELAY) : .85 * Math.exp(-since * 5.5)
      : THREE.MathUtils.damp(s.flash, 0, 8, dt);
    sky.uMix.value = s.mix;
    sky.uWave.value = s.wave;
    sky.uDim.value = s.dim;
    sky.uFlash.value = s.flash * (reduced.matches ? .35 : 1);
    const view = camera.current;
    if (view.video !== s.video) {
      field.videoTexture?.dispose();
      field.videoTexture = view.video ? new THREE.VideoTexture(view.video) : null;
      sky.uVideo.value = field.videoTexture ?? field.blank;
      s.video = view.video;
    }
    if (view.video?.videoWidth) sky.uVideoAspect.value = view.video.videoWidth / view.video.videoHeight;
    sky.uVideoOn.value = THREE.MathUtils.damp(sky.uVideoOn.value, view.video?.videoWidth && view.show ? 1 : 0, 5, dt);
  });
  return <>
    <mesh geometry={field.skyGeom} material={field.sky} frustumCulled={false} renderOrder={-1} dispose={null}/>
    <mesh geometry={field.geom} material={field.material} frustumCulled={false} dispose={null}/>
  </>;
}
