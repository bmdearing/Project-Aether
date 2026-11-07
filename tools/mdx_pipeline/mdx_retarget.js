// Bakes another model's sequences onto this model's skeleton (models.json
// "retarget"). Used when two models have unrelated rigs, e.g. a classic WC3
// caster driven by a Reforged hero's clips.
//
// Both rigs use MDX's convention: no bone has a rest orientation, so a
// bone's WORLD matrix is the delta it applies to the bind-pose mesh, and its
// rotation part is a world-space rotation away from the bind pose. Bind poses
// differ between rigs, so rotations are taken relative to each model's own
// reference pose (the first frame of its idle):
//   R_target(t) = R_source(t) * inverse(R_source(ref)) * R_target(ref)
// So the source's idle plays as the target's own idle, and every other clip
// is the source's motion away from its idle.
//
// Mapped bones ("map": target -> source name):
//   "source": the pivot follows the source bone's pivot, its movement scaled
//     by the hip-height ratio (root and core bones).
//   otherwise the pivot stays attached to the target parent (limbs).
//   "rotate": false keeps the target's reference rotation (position only).
// Unmapped bones (hair, cape, effect bones) loop the target's own idle clip.
const { mat4, quat, vec3 } = require("gl-matrix");

function worldMatrices(model, frameMs, seq, bakeLocal) {
  const worlds = new Array(model.Nodes.length);
  const visit = (i) => {
    if (worlds[i]) return worlds[i];
    const node = model.Nodes[i];
    if (!node) return (worlds[i] = mat4.create());
    const local = bakeLocal(node, frameMs, seq);
    const hasParent = node.Parent || node.Parent === 0;
    worlds[i] = hasParent ? mat4.multiply(mat4.create(), visit(node.Parent), local) : local;
    return worlds[i];
  };
  for (let i = 0; i < model.Nodes.length; ++i) visit(i);
  return worlds;
}

function rotationOf(m) {
  return quat.normalize(quat.create(), mat4.getRotation(quat.create(), m));
}

function pivotAt(world, pivot) {
  return vec3.transformMat4(vec3.create(), pivot, world);
}

function findSeq(model, name) {
  const seq = model.Sequences.find((s) => s.Name === name);
  if (!seq) throw new Error(`retarget: no sequence "${name}" in ${model.Info ? model.Info.Name : "model"}`);
  return seq;
}

function nodeIndex(model, name) {
  const i = model.Nodes.findIndex((n) => n && n.Name === name);
  if (i < 0) throw new Error(`retarget: no bone "${name}"`);
  return i;
}

// Returns [{ name, durationMs, moveSpeed, frames: [{ timeSec, locals: Map(nodeIdx -> {t, r, s}) }] }].
// locals are in MDX space (convert before writing glTF).
function retarget(target, source, opts, helpers) {
  const { bakeLocalMatrix, evalQuat, evalVec3, nodeHasAnimation, sampleRateHz } = helpers;
  const targetRefSeq = findSeq(target, opts.target_ref);
  const sourceRefSeq = findSeq(source, opts.source_ref);
  const tRef = worldMatrices(target, targetRefSeq.Interval[0], targetRefSeq, bakeLocalMatrix);
  const sRef = worldMatrices(source, sourceRefSeq.Interval[0], sourceRefSeq, bakeLocalMatrix);

  const map = new Map();
  for (const [tName, spec] of Object.entries(opts.map)) {
    const s = typeof spec === "string" ? { bone: spec } : spec;
    map.set(nodeIndex(target, tName), {
      src: nodeIndex(source, s.bone),
      position: s.position || "attach",
      rotate: s.rotate !== false,
    });
  }
  // Hip-height ratio scales the source's movement to the target's size.
  const tHip = pivotAt(tRef[nodeIndex(target, opts.hip[0])], target.Nodes[nodeIndex(target, opts.hip[0])].PivotPoint)[2];
  const sHip = pivotAt(sRef[nodeIndex(source, opts.hip[1])], source.Nodes[nodeIndex(source, opts.hip[1])].PivotPoint)[2];
  const k = tHip / sHip;

  // Bones in parent-first order.
  const order = [];
  const seen = new Set();
  const add = (i) => {
    if (seen.has(i)) return;
    const node = target.Nodes[i];
    if (node && (node.Parent || node.Parent === 0)) add(node.Parent);
    seen.add(i);
    order.push(i);
  };
  for (let i = 0; i < target.Nodes.length; ++i) add(i);
  const emitted = order.filter((i) => target.Nodes[i] && (map.has(i) || nodeHasAnimation(target.Nodes[i])));

  const refRot = new Map();
  for (const [ti, m] of map) {
    refRot.set(ti, { s: quat.invert(quat.create(), rotationOf(sRef[m.src])), t: rotationOf(tRef[ti]) });
  }

  const idleLen = Math.max(targetRefSeq.Interval[1] - targetRefSeq.Interval[0], 1);
  const clips = [];
  for (const clip of opts.clips) {
    const seq = findSeq(source, clip.from);
    const [start, end] = seq.Interval;
    const durationMs = Math.max(end - start, 1);
    const stepMs = 1000 / sampleRateHz;
    const count = Math.max(2, Math.ceil(durationMs / stepMs) + 1);
    const frames = [];
    for (let f = 0; f < count; ++f) {
      const frameMs = Math.min(start + f * stepMs, end);
      const idleMs = targetRefSeq.Interval[0] + ((frameMs - start) % idleLen);
      const sW = worldMatrices(source, frameMs, seq, bakeLocalMatrix);
      const tW = new Array(target.Nodes.length);
      const locals = new Map();
      for (const i of order) {
        const node = target.Nodes[i];
        if (!node) continue;
        const hasParent = node.Parent || node.Parent === 0;
        const parentW = hasParent ? tW[node.Parent] : mat4.create();
        const m = map.get(i);
        if (!m) {
          const local = bakeLocalMatrix(node, idleMs, targetRefSeq);
          tW[i] = mat4.multiply(mat4.create(), parentW, local);
          if (nodeHasAnimation(node)) {
            locals.set(i, {
              t: mat4.getTranslation(vec3.create(), local),
              r: quat.normalize(quat.create(), evalQuat(node.Rotation, idleMs, [0, 0, 0, 1], targetRefSeq)),
              s: evalVec3(node.Scaling, idleMs, [1, 1, 1], targetRefSeq),
            });
          }
          continue;
        }
        const rr = refRot.get(i);
        const rot = m.rotate
          ? quat.multiply(quat.create(), quat.multiply(quat.create(), rotationOf(sW[m.src]), rr.s), rr.t)
          : rr.t;
        const pivot = node.PivotPoint;
        let at;
        if (m.position === "source") {
          const sp = source.Nodes[m.src].PivotPoint;
          const moved = vec3.subtract(vec3.create(), pivotAt(sW[m.src], sp), pivotAt(sRef[m.src], sp));
          at = vec3.scaleAndAdd(vec3.create(), pivotAt(tRef[i], pivot), moved, k);
        } else {
          at = pivotAt(parentW, pivot);
        }
        // World = Translate(at) * R * Translate(-pivot).
        const world = mat4.fromRotationTranslation(mat4.create(), rot, at);
        mat4.translate(world, world, vec3.negate(vec3.create(), pivot));
        tW[i] = world;
        const local = mat4.multiply(mat4.create(), mat4.invert(mat4.create(), parentW), world);
        locals.set(i, { t: mat4.getTranslation(vec3.create(), local), r: rotationOf(local), s: [1, 1, 1] });
      }
      frames.push({ timeSec: (frameMs - start) / 1000, locals });
    }
    // Keep quaternions on one hemisphere so linear sampling doesn't flip.
    for (const i of emitted) {
      let prev = null;
      for (const fr of frames) {
        const l = fr.locals.get(i);
        if (!l) continue;
        if (prev && quat.dot(prev, l.r) < 0) quat.scale(l.r, l.r, -1);
        prev = l.r;
      }
    }
    clips.push({ name: clip.name, from: clip.from, visibility: clip.visibility || opts.target_ref,
      durationMs, moveSpeed: (seq.MoveSpeed || 0) * k, frames });
  }
  return { clips, emitted, k };
}

module.exports = { retarget };
