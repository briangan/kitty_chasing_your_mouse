// MartialArtistView.swift  —  "Kitty Chasing Your Mouse"
// A cartoon martial artist (bare chest, dark baggy pants, orange sash) drawn in code with
// CoreGraphics in the same "kitty units" as KittyView (origin = between the feet, 1 unit ≈ 1.25 px).
//
// Pose mapping (same skeleton as KittyView: drawRunner / drawSit / drawSleep):
//   run   (chasing) ... side-view sprint, forward lean, fists pumping, sash flying
//   hold  (caught)  ... wide horse stance, front fist punches the pointer again and again,
//                       with an impact burst on every hit (instead of biting)
//   sit   (waiting) ... ready stance, guard up, gentle bounce; when petted he raises a fist and laughs
//   sleep (nap)     ... cross-legged meditation, eyes closed, hands on knees, slow breathing
//
// IMPORTANT: a standing human is much taller than the kitty, so the pointer target (where his
// fist lands) differs from the kitty's mouth. This file overrides `mouthAnchor`, which the
// controller must use instead of the global `mouthRel` (see the notes next to CharacterView).

import Cocoa

// MARK: Palette

private let maSkin       = NSColor(srgbRed: 0.973, green: 0.784, blue: 0.592, alpha: 1)
private let maSkinShade  = NSColor(srgbRed: 0.918, green: 0.667, blue: 0.482, alpha: 1)
private let maHair       = NSColor(srgbRed: 0.133, green: 0.098, blue: 0.110, alpha: 1)
private let maHairHi     = NSColor(srgbRed: 0.310, green: 0.250, blue: 0.270, alpha: 1)
private let maPants      = NSColor(srgbRed: 0.255, green: 0.212, blue: 0.216, alpha: 1)
private let maPantsShade = NSColor(srgbRed: 0.176, green: 0.145, blue: 0.149, alpha: 1)
private let maPantsHi    = NSColor(srgbRed: 0.380, green: 0.320, blue: 0.310, alpha: 1)
private let maSash       = NSColor(srgbRed: 0.953, green: 0.627, blue: 0.122, alpha: 1)
private let maSashDark   = NSColor(srgbRed: 0.816, green: 0.463, blue: 0.063, alpha: 1)
private let maMouthIn    = NSColor(srgbRed: 0.545, green: 0.145, blue: 0.180, alpha: 1)

/// Where his fist meets the pointer (figure units, facing right).
private let punchTarget = CGPoint(x: 28, y: 32)

private func lerp(_ a: CGFloat, _ b: CGFloat, _ t: CGFloat) -> CGFloat { a + (b - a) * t }
private func lerp(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { P(lerp(a.x, b.x, t), lerp(a.y, b.y, t)) }

final class MartialArtistView: CharacterView {

    /// Pointer position relative to the feet (screen points, facing right): the punching fist.
    var mouthAnchor: CGPoint { CGPoint(x: punchTarget.x * unitScale, y: punchTarget.y * unitScale) }

    // MARK: - Chasing: side-view sprint (hold = punching the caught pointer)

    override func drawRunner(_ ctx: CGContext, holding: Bool) {
        if holding { drawPunching(ctx); return }

        let g = max(0.4, gait)
        let b = abs(sin(phase)) * 2.0 * g
        let lean: CGFloat = 0.22 + 0.10 * g
        let H = P(0, 22 + b)                                            // hips
        let S = P(H.x + sin(lean) * 14, H.y + cos(lean) * 14)           // shoulders

        // Leg: thigh swing + knee flex (recovering leg folds up behind)
        func legPoints(_ off: CGFloat) -> (K: CGPoint, A: CGPoint) {
            let th = sin(phase + off) * 0.95 * g
            let flex = (0.55 + 0.55 * cos(phase + off)) * g
            let K = P(H.x + sin(th) * 11, H.y - cos(th) * 11)
            let psi = th - flex
            let A = P(K.x + sin(psi) * 11, K.y - cos(psi) * 11)
            return (K, A)
        }
        func drawLeg(_ off: CGFloat, far: Bool) {
            let p = legPoints(off)
            let M = P(p.K.x + (p.A.x - p.K.x) * 0.62, p.K.y + (p.A.y - p.K.y) * 0.62)
            let skin = far ? maSkinShade : maSkin
            stub(M, p.A, width: 3.6, color: skin)
            blob(ctx, P(p.A.x + 2.6, p.A.y - 0.8), 4.2, 2.0, angle: -0.1, fill: skin)
            chain([H, p.K, M], widths: [9, 7.6], color: far ? maPantsShade : maPants)
        }
        // Arm: upper arm swings, forearm stays bent with the fist forward
        func armPoints(_ off: CGFloat) -> (E: CGPoint, F: CGPoint) {
            let al = sin(phase + off) * 0.95 * g
            let E = P(S.x + sin(al) * 8, S.y - 1.5 - cos(al) * 8)
            let be = al + 1.75
            let F = P(E.x + sin(be) * 7.5, E.y - cos(be) * 7.5)
            return (E, F)
        }
        func drawArm(_ off: CGFloat, far: Bool) {
            let p = armPoints(off)
            let skin = far ? maSkinShade : maSkin
            chain([P(S.x + 0.5, S.y - 1.5), p.E, p.F], widths: [5, 4.4], color: skin)
            fist(ctx, p.F, r: 3.3, color: skin)
        }
        func ribbon(_ p0: CGPoint, _ p1: CGPoint, _ p2: CGPoint, _ p3: CGPoint) {
            let path = NSBezierPath()
            path.move(to: p0)
            path.curve(to: p3, controlPoint1: p1, controlPoint2: p2)
            path.lineCapStyle = .round
            path.lineWidth = 3.4 + lineW * 2
            ink.setStroke()
            path.stroke()
            path.lineWidth = 3.4
            maSash.setStroke()
            path.stroke()
        }

        // Far side first
        drawArm(0, far: true)                        // far arm swings against the near arm
        drawLeg(.pi, far: true)

        // Sash tails streaming behind
        let f = sin(time * 9) * 1.5
        ribbon(P(H.x - 3, H.y + 4), P(H.x - 9, H.y + 6 + f), P(H.x - 13, H.y + 2 - f), P(H.x - 18, H.y + 4 + f))
        ribbon(P(H.x - 3, H.y + 3), P(H.x - 8, H.y + 1), P(H.x - 12, H.y - 2 + f), P(H.x - 16, H.y - 1 - f))

        // Torso (side view), hips, sash band
        let C = P((H.x + S.x) / 2, (H.y + S.y) / 2)
        blob(ctx, C, 6.0, 9.4, angle: -lean, fill: maSkin)
        for k: CGFloat in [0, 1, 2] {                                    // chest / ab hints on the front
            line(P(C.x + 1.4 + sin(lean) * (k - 1) * 3, C.y + 2.6 - k * 2.8),
                 P(C.x + 5.0 + sin(lean) * (k - 1) * 3, C.y + 2.6 - k * 2.8 + 0.2),
                 width: 0.8, color: ink.withAlphaComponent(0.5))
        }
        blob(ctx, P(H.x + 0.5, H.y + 1), 8.2, 6.3, fill: maPants)
        blob(ctx, P(H.x + 0.9, H.y + 4.6), 7.2, 2.2, angle: -lean, fill: maSash)
        blob(ctx, P(H.x - 2.2, H.y + 4.2), 2.3, 2.5, fill: maSashDark)

        // Near side
        drawLeg(0, far: false)
        blob(ctx, P(S.x + 0.5, S.y - 1.2), 4.3, 4.1, fill: maSkin)       // shoulder muscle
        drawArm(.pi, far: false)

        // Head (profile, gritted determination)
        drawSideHead(ctx, at: P(S.x + 3.2, S.y + 9.6), tilt: -0.10, mouthOpen: 0, eyes: .open)
    }

    // MARK: - Catch: horse stance, repeated straight punches at the pointer

    private func drawPunching(_ ctx: CGContext) {
        // Punch cycle: snap out, hold on contact, pull back
        let u = (time * 1.7).truncatingRemainder(dividingBy: 1)
        var e: CGFloat = u < 0.16 ? u / 0.16 : (u < 0.42 ? 1 : max(0, 1 - (u - 0.42) / 0.30))
        e = e * e * (3 - 2 * e)
        let push = e * 1.2

        // Legs: wide, bent
        stanceLeg(ctx, hip: P(-6, 17.5), knee: P(-17.5, 10.5), ankle: P(-17, 3), foot: P(-19, 1.6), footAngle: 0.12)
        stanceLeg(ctx, hip: P(6, 17.5), knee: P(17.5, 10.5), ankle: P(17, 3), foot: P(19, 1.6), footAngle: -0.12)
        blob(ctx, P(0, 19), 11.5, 6.4, fill: maPants)

        // Torso + sash
        let waist = P(push * 0.5, 19)
        drawFrontTorso(ctx, waist: waist)
        drawSash(ctx, at: waist)

        // Rear arm in guard
        let rs = P(waist.x - 8.6, 32.6)
        chain([rs, P(rs.x - 5.4, 25), P(-7.5 + push * 0.5, 31.5)], widths: [5.2, 4.6], color: maSkin)
        fist(ctx, P(-7.5 + push * 0.5, 31.5), r: 3.6, color: maSkin)

        // Front arm: the punch. At full extension the fist's front edge is exactly on the pointer.
        let sh = P(waist.x + 8.6, 32.6)
        let F = P(lerp(13, 24.2, e) + push * 0.4, lerp(30.8, 32.0, e))
        let E = lerp(P(11.5 + push * 0.4, 24.5), P(sh.x + (F.x - sh.x) * 0.52, 31.8), e)

        // Impact burst + pointer first, so the fist lands on top of them
        if showPointer {
            let hit = max(0, (e - 0.85) / 0.15)
            if hit > 0 { drawImpact(ctx, hit) }
            drawPunchedPointer(ctx, jolt: hit)
        }
        blob(ctx, P(sh.x, sh.y - 0.6), 4.5, 4.3, fill: maSkin)           // shoulder muscle
        chain([P(sh.x, sh.y - 0.6), E, F], widths: [5.8, 5.0], color: maSkin)
        fist(ctx, F, r: 3.9, color: maSkin)

        // Head: turned toward the target, shouting
        let shout: CGFloat = 0.55 + 0.25 * e
        drawFrontHead(ctx, at: P(1 + e * 0.9, 43.6), tilt: -0.05 * e, eyes: .open,
                      mouthOpen: shout, anger: 1, turn: 0.85)
    }

    // MARK: - Waiting: ready stance (also the yawn, and the joyful raised fist when petted)

    override func drawSit(_ ctx: CGContext) {
        let bounce = sin(time * 3.2) * 0.6
        let k = lookUp

        stanceLeg(ctx, hip: P(-5, 21 + bounce), knee: P(-12, 12.5), ankle: P(-10, 2.6), foot: P(-11.5, 1.6), footAngle: 0.1)
        stanceLeg(ctx, hip: P(5, 21 + bounce), knee: P(12, 12.5), ankle: P(10, 2.6), foot: P(11.5, 1.6), footAngle: -0.1)
        blob(ctx, P(0, 22 + bounce), 10, 6.4, fill: maPants)

        let waist = P(0, 23 + bounce)
        drawFrontTorso(ctx, waist: waist, lift: sin(time * 2.2) * 0.25)
        drawSash(ctx, at: waist)

        // Left arm: fist up in guard
        let lsh = P(-8.4, waist.y + 13.4)
        let lF = P(-8.8, waist.y + 10.4)
        chain([lsh, P(-14, waist.y + 4.4), lF], widths: [5.2, 4.6], color: maSkin)
        fist(ctx, lF, r: 3.5, color: maSkin)

        // Right arm: guard, or fist raised high when petted
        let rsh = P(8.4, waist.y + 13.4)
        let rE = lerp(P(14, waist.y + 4.4), P(15, 46), k)
        let rF = lerp(P(8.8, waist.y + 10.4), P(13, 59 + sin(time * 10) * 1.2 * k), k)
        chain([rsh, rE, rF], widths: [5.2, 4.6], color: maSkin)
        fist(ctx, rF, r: 3.5, color: maSkin)

        // Head
        let blink = time.truncatingRemainder(dividingBy: 3.6) > 3.45
        let laughing = mouthOpen > 0.3 || k > 0.3
        let eyes: Eyes = laughing ? .happy : (blink ? .sleepy : .open)
        drawFrontHead(ctx, at: P(0, waist.y + 24.4), tilt: k * 0.12 + sin(time * 0.9) * 0.02,
                      eyes: eyes, mouthOpen: mouthOpen, anger: laughing ? 0 : 0.25, turn: 0)
    }

    // MARK: - Nap: cross-legged meditation

    override func drawSleep(_ ctx: CGContext) {
        let br = sin(time * 1.8) * 0.35

        // Seat: pelvis, then torso, then the crossed legs in front
        blob(ctx, P(0, 11), 12, 5.5, fill: maPants)
        let waist = P(0, 12.2)
        drawFrontTorso(ctx, waist: waist, lift: br)
        drawSash(ctx, at: waist, tailLength: 6)

        // Folded legs (baggy pants) and the crossed feet in front
        blob(ctx, P(-14, 6.6), 13, 6.6, angle: 0.06, fill: maPants)
        blob(ctx, P(14, 6.6), 13, 6.6, angle: -0.06, fill: maPants)
        blob(ctx, P(-3, 4.8), 7.2, 3.3, angle: 0.05, fill: maSkin)
        blob(ctx, P(3.5, 3.0), 6.2, 2.8, angle: -0.05, fill: maSkin)
        for dx: CGFloat in [-1.6, 0.4, 2.4] {
            line(P(3.8 + dx, 4.0), P(4.2 + dx, 2.6), width: 0.7, color: ink.withAlphaComponent(0.6))
        }

        // Arms resting on the knees, thumb and finger touching
        for s: CGFloat in [-1, 1] {
            let sh = P(s * 8.4, waist.y + 13.4 + br)
            let hand = P(s * 21.5, 13.4)
            chain([sh, P(s * 14.6, 19.6), hand], widths: [5.0, 4.4], color: maSkin)
            blob(ctx, hand, 3.3, 2.7, fill: maSkin)
            let ring = NSBezierPath(ovalIn: NSRect(x: hand.x - s * 3.6 - 0.9, y: hand.y + 1.1, width: 1.8, height: 1.8))
            inkStroke(ring, 0.7)
        }

        // Calm face, eyes closed
        drawFrontHead(ctx, at: P(0, waist.y + 25.6 + br), tilt: 0, eyes: .sleepy, mouthOpen: 0,
                      anger: -0.4, turn: 0)
    }

    // MARK: - Shared body parts ------------------------------------------------

    /// Outline every segment first, then fill them all, so joints don't show seams.
    private func chain(_ pts: [CGPoint], widths: [CGFloat], color: NSColor) {
        for i in 0..<(pts.count - 1) {
            line(pts[i], pts[i + 1], width: widths[i] + lineW * 2, color: ink)
        }
        for i in 0..<(pts.count - 1) {
            line(pts[i], pts[i + 1], width: widths[i], color: color)
        }
    }

    private func fist(_ ctx: CGContext, _ c: CGPoint, r: CGFloat, color: NSColor) {
        blob(ctx, c, r * 1.1, r, fill: color)
        for k: CGFloat in [-0.55, 0, 0.55] {
            line(P(c.x + r * 0.1, c.y + k * r), P(c.x + r * 0.8, c.y + k * r), width: 0.7, color: ink.withAlphaComponent(0.6))
        }
    }

    /// Bent leg in baggy pants with a bare ankle and foot.
    private func stanceLeg(_ ctx: CGContext, hip: CGPoint, knee: CGPoint, ankle: CGPoint,
                           foot: CGPoint, footAngle: CGFloat) {
        let m = P(knee.x + (ankle.x - knee.x) * 0.55, knee.y + (ankle.y - knee.y) * 0.55)
        stub(m, ankle, width: 3.8, color: maSkin)
        blob(ctx, foot, 5.0, 2.3, angle: footAngle, fill: maSkin)
        let s: CGFloat = foot.x >= 0 ? 1 : -1
        for k: CGFloat in [-0.8, 0, 0.8] {
            line(P(foot.x + s * 2.8, foot.y + 0.4 + k), P(foot.x + s * 4.4, foot.y + 0.4 + k * 1.3),
                 width: 0.6, color: ink.withAlphaComponent(0.6))
        }
        chain([hip, knee, m], widths: [10, 8], color: maPants)
        line(P(knee.x - 1, knee.y + 3), P(knee.x + 1, knee.y - 1), width: 0.8, color: maPantsHi)   // cloth fold
    }

    /// Bare front torso with pecs, abs and shaded sides. `waist` is the centre of the waistline.
    private func drawFrontTorso(_ ctx: CGContext, waist w: CGPoint, lift: CGFloat = 0) {
        let torso = NSBezierPath()
        torso.move(to: P(w.x - 6.0, w.y))
        torso.curve(to: P(w.x - 8.8, w.y + 14.2 + lift),
                    controlPoint1: P(w.x - 7.4, w.y + 5), controlPoint2: P(w.x - 9.8, w.y + 10))
        torso.curve(to: P(w.x - 3.2, w.y + 15.8 + lift),
                    controlPoint1: P(w.x - 7.6, w.y + 15.4 + lift), controlPoint2: P(w.x - 5, w.y + 15.8 + lift))
        torso.line(to: P(w.x + 3.2, w.y + 15.8 + lift))
        torso.curve(to: P(w.x + 8.8, w.y + 14.2 + lift),
                    controlPoint1: P(w.x + 5, w.y + 15.8 + lift), controlPoint2: P(w.x + 7.6, w.y + 15.4 + lift))
        torso.curve(to: P(w.x + 6.0, w.y),
                    controlPoint1: P(w.x + 9.8, w.y + 10), controlPoint2: P(w.x + 7.4, w.y + 5))
        maSkin.setFill()
        torso.fill()
        clipped(ctx, to: torso) {
            blob(ctx, P(w.x - 9.6, w.y + 6), 3.6, 9, fill: maSkinShade, stroke: false)
            blob(ctx, P(w.x + 9.6, w.y + 6), 3.6, 9, fill: maSkinShade, stroke: false)
        }
        let m = NSBezierPath()
        m.move(to: P(w.x - 7.2, w.y + 9.8 + lift))
        m.curve(to: P(w.x - 0.6, w.y + 9.2 + lift), controlPoint1: P(w.x - 5.2, w.y + 7.0 + lift), controlPoint2: P(w.x - 2.6, w.y + 7.2 + lift))
        m.move(to: P(w.x + 7.2, w.y + 9.8 + lift))
        m.curve(to: P(w.x + 0.6, w.y + 9.2 + lift), controlPoint1: P(w.x + 5.2, w.y + 7.0 + lift), controlPoint2: P(w.x + 2.6, w.y + 7.2 + lift))
        m.move(to: P(w.x, w.y + 7.4)); m.line(to: P(w.x, w.y + 1.6))
        for yy: CGFloat in [5.6, 3.5, 1.5] {
            m.move(to: P(w.x - 3.8, w.y + yy)); m.line(to: P(w.x - 0.6, w.y + yy + 0.2))
            m.move(to: P(w.x + 3.8, w.y + yy)); m.line(to: P(w.x + 0.6, w.y + yy + 0.2))
        }
        m.lineWidth = 0.8
        m.lineCapStyle = .round
        ink.withAlphaComponent(0.5).setStroke()
        m.stroke()
        for s: CGFloat in [-1, 1] {
            blob(ctx, P(w.x + s * 4.4, w.y + 10.2 + lift), 0.55, 0.55, fill: ink, stroke: false)
        }
        inkStroke(torso)
    }

    /// Orange sash with a knot and two hanging tails.
    private func drawSash(_ ctx: CGContext, at w: CGPoint, tailLength: CGFloat = 10) {
        let band = NSBezierPath(roundedRect: NSRect(x: w.x - 7.2, y: w.y - 1.8, width: 14.4, height: 4.6),
                                xRadius: 1.4, yRadius: 1.4)
        maSash.setFill()
        band.fill()
        inkStroke(band, 1.3)
        let tails: [(CGFloat, CGFloat)] = [(-1, -1), (1, 1)]
        for (dx, sway) in tails {
            let t = NSBezierPath()
            t.move(to: P(w.x + dx * 0.4 - 1.2, w.y - 1.6))
            t.line(to: P(w.x + dx * 0.4 + 1.2, w.y - 1.6))
            t.line(to: P(w.x + dx * 3.6 + sway * 1.2 + 1.5, w.y - 1.6 - tailLength))
            t.line(to: P(w.x + dx * 3.6 + sway * 1.2 - 1.9, w.y - 1.6 - tailLength + 1.0))
            t.close()
            maSash.setFill()
            t.fill()
            inkStroke(t, 1.2)
        }
        blob(ctx, P(w.x - 0.6, w.y + 0.5), 2.3, 2.5, fill: maSashDark, width: 1.2)
    }

    // MARK: - Heads ------------------------------------------------------------

    /// Front-facing head. `turn` (0…1) slides the face toward +x for a 3/4 look; `anger` > 0
    /// slants the brows down toward the nose, < 0 relaxes them.
    private func drawFrontHead(_ ctx: CGContext, at c: CGPoint, tilt: CGFloat, eyes: Eyes,
                               mouthOpen: CGFloat, anger: CGFloat, turn: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: tilt)
        let fx = turn * 2.4

        blob(ctx, P(fx * 0.3, -9.2), 3.4, 3.2, fill: maSkinShade)                        // neck
        blob(ctx, P(-7.7 + fx * 0.3, -0.8), 1.7, 2.4, fill: maSkinShade)                 // ears
        if turn < 0.5 { blob(ctx, P(7.7, -0.8), 1.7, 2.4, fill: maSkinShade) }
        blob(ctx, P(fx * 0.5, -0.6), 7.4, 8.6, fill: maSkin)                             // face

        // Eyes
        for s: CGFloat in [-1, 1] {
            let ex = s * 3.3 + fx
            let ey: CGFloat = -0.8
            switch eyes {
            case .open:
                blob(ctx, P(ex, ey), 2.0, 1.7, fill: snow, width: 0.8)
                blob(ctx, P(ex + turn * 0.6, ey), 1.2, 1.5, fill: ink, stroke: false)
                blob(ctx, P(ex + turn * 0.6 + 0.4, ey + 0.6), 0.45, 0.45, fill: snow, stroke: false)
            case .sleepy, .happy:
                let bend: CGFloat = (eyes == .happy) ? 2.6 : -2.2
                let p = NSBezierPath()
                p.move(to: P(ex - 2.2, ey))
                p.curve(to: P(ex + 2.2, ey),
                        controlPoint1: P(ex - 1.2, ey + bend), controlPoint2: P(ex + 1.2, ey + bend))
                inkStroke(p, 1.1)
            }
            // Brows (thick, slanting toward the nose when angry)
            let inner = P(s * 1.3 + fx, 2.6 - anger * 1.8)
            let outer = P(s * 5.6 + fx, 2.8 + anger * 0.6 + (anger < 0 ? 0.6 : 0))
            line(inner, outer, width: 1.5, color: maHair)
        }

        // Nose and mouth
        line(P(fx + 0.2, -0.4), P(fx - 0.5, -3.0), width: 0.9, color: ink.withAlphaComponent(0.55))
        line(P(fx - 1.2, -3.2), P(fx + 0.6, -3.2), width: 0.8, color: ink.withAlphaComponent(0.55))
        let mo = min(1, max(0, mouthOpen))
        if mo > 0.05 {
            let ry = 0.9 + 3.0 * mo
            let m = NSBezierPath(ovalIn: NSRect(x: fx - 2.7, y: -5.9 - ry, width: 5.4, height: ry * 2))
            maMouthIn.setFill()
            m.fill()
            clipped(ctx, to: m) {
                blob(ctx, P(fx, -5.9 - ry + 0.6), 2.2, 1.2, fill: NSColor(srgbRed: 0.93, green: 0.45, blue: 0.5, alpha: 1), stroke: false)
                NSColor.white.setFill()
                NSBezierPath(rect: NSRect(x: fx - 2.7, y: -5.9 + ry - 1.3, width: 5.4, height: 1.3)).fill()
            }
            inkStroke(m, 1.0)
        } else {
            let m = NSBezierPath()
            m.move(to: P(fx - 2.2, -5.7))
            m.curve(to: P(fx + 2.2, -5.7), controlPoint1: P(fx - 1, -5.9 - anger * 0.2), controlPoint2: P(fx + 1, -5.9 - anger * 0.2))
            inkStroke(m, 1.0)
        }

        // Hair: bowl cut with a spiky fringe and thin sideburns
        let hair = NSBezierPath()
        hair.move(to: P(-8.6, -6.4))
        hair.line(to: P(-8.6, -2.8))
        hair.curve(to: P(8.6, -2.8), controlPoint1: P(-11.6, 14.5), controlPoint2: P(11.6, 14.5))
        hair.line(to: P(8.6, -6.4))
        hair.line(to: P(7.4, -6.4))
        hair.line(to: P(6.9, -0.2))
        for pt in [P(6.2, 3.2), P(4.4, 1.2), P(3.0, 4.0), P(1.0, 1.6), P(-0.8, 4.2),
                   P(-2.6, 1.8), P(-4.4, 3.8), P(-6.2, 1.2), P(-6.9, -0.2)] { hair.line(to: pt) }
        hair.line(to: P(-7.4, -6.4))
        hair.close()
        maHair.setFill()
        hair.fill()
        inkStroke(hair, 1.0)
        let frontTufts: [(CGFloat, CGFloat)] = [(-4.5, 3.0), (-0.5, 3.6), (3.6, 2.6)]   // messy tufts on top
        for (x, h) in frontTufts {
            let t = NSBezierPath()
            t.move(to: P(x - 2, 9.0))
            t.line(to: P(x + 0.4, 9.2 + h))
            t.line(to: P(x + 2, 9.0))
            t.close()
            maHair.setFill()
            t.fill()
            inkStroke(t, 0.9)
        }
        let hi = NSBezierPath()
        hi.move(to: P(-5, 8.2))
        hi.curve(to: P(2.5, 9.0), controlPoint1: P(-3.5, 9.8), controlPoint2: P(0, 10))
        hi.lineWidth = 1.0
        hi.lineCapStyle = .round
        maHairHi.setStroke()
        hi.stroke()

        ctx.restoreGState()
    }

    /// Profile head facing right (used while sprinting).
    private func drawSideHead(_ ctx: CGContext, at c: CGPoint, tilt: CGFloat, mouthOpen: CGFloat, eyes: Eyes) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: tilt)

        blob(ctx, P(-0.5, -8.6), 3.3, 3.2, fill: maSkinShade)                            // neck
        blob(ctx, P(0.8, -0.8), 7.4, 8.3, fill: maSkin)                                  // face / skull
        blob(ctx, P(4.2, -6.2), 3.2, 2.6, fill: maSkin, stroke: false)                   // chin
        let nose = NSBezierPath()
        nose.move(to: P(7.2, 0.4))
        nose.line(to: P(9.5, -1.6))
        nose.line(to: P(7.4, -2.7))
        nose.close()
        maSkin.setFill()
        nose.fill()
        inkStroke(nose, 1.0)
        blob(ctx, P(-1.6, -0.6), 1.7, 2.3, fill: maSkinShade)                            // ear

        // Eye + fierce brow
        if eyes == .open {
            blob(ctx, P(4.5, 0.6), 2.0, 1.7, fill: snow, width: 0.8)
            blob(ctx, P(5.1, 0.6), 1.15, 1.5, fill: ink, stroke: false)
            blob(ctx, P(5.5, 1.2), 0.4, 0.4, fill: snow, stroke: false)
        } else {
            let p = NSBezierPath()
            p.move(to: P(2.6, 0.6))
            p.curve(to: P(6.4, 0.6), controlPoint1: P(3.6, -1.6), controlPoint2: P(5.4, -1.6))
            inkStroke(p, 1.1)
        }
        line(P(2.0, 3.6), P(7.0, 2.0), width: 1.6, color: maHair)

        // Mouth: tight, set jaw (or open when shouting)
        let mo = min(1, max(0, mouthOpen))
        if mo > 0.05 {
            let m = NSBezierPath(ovalIn: NSRect(x: 5.0, y: -5.6 - mo * 2, width: 3.0, height: 1.0 + mo * 3.5))
            maMouthIn.setFill()
            m.fill()
            inkStroke(m, 0.9)
        } else {
            line(P(5.2, -4.6), P(7.6, -4.3), width: 1.0, color: ink)
        }

        // Hair: swept back with a spiky fringe
        let hair = NSBezierPath()
        hair.move(to: P(7.0, 3.8))
        hair.curve(to: P(-8.8, -5.5), controlPoint1: P(5.5, 13.5), controlPoint2: P(-11.5, 11.5))
        hair.line(to: P(-6.4, -6.8))
        hair.line(to: P(-4.2, -3.6))
        hair.line(to: P(-3.6, 0.2))
        for pt in [P(-2.2, 2.4), P(-0.2, 1.2), P(1.6, 3.6), P(3.2, 1.8), P(4.6, 4.2), P(5.8, 2.6)] { hair.line(to: pt) }
        hair.close()
        maHair.setFill()
        hair.fill()
        inkStroke(hair, 1.0)
        let sideTufts: [(CGFloat, CGFloat)] = [(-5, 3.0), (-1.2, 3.8), (2.8, 2.8)]
        for (x, h) in sideTufts {
            let t = NSBezierPath()
            t.move(to: P(x - 2, 8.6))
            t.line(to: P(x + 0.2, 8.8 + h))
            t.line(to: P(x + 2, 8.4))
            t.close()
            maHair.setFill()
            t.fill()
            inkStroke(t, 0.9)
        }
        let hi = NSBezierPath()
        hi.move(to: P(-4.5, 7.6))
        hi.curve(to: P(3, 8.4), controlPoint1: P(-2.5, 9.2), controlPoint2: P(1, 9.4))
        hi.lineWidth = 1.0
        hi.lineCapStyle = .round
        maHairHi.setStroke()
        hi.stroke()

        ctx.restoreGState()
    }

    // MARK: - Punch effects -----------------------------------------------------

    /// Radiating hit lines around the pointer.
    private func drawImpact(_ ctx: CGContext, _ amount: CGFloat) {
        for i in 0..<7 {
            let a = CGFloat(i) * CGFloat.pi * 2 / 7 - 0.4
            let d = P(cos(a), sin(a))
            let r0 = 5 + amount * 1.5, r1 = 9 + amount * 3.5
            line(P(punchTarget.x + 2 + d.x * r0, punchTarget.y + d.y * r0),
                 P(punchTarget.x + 2 + d.x * r1, punchTarget.y + d.y * r1),
                 width: 1.8, color: maSash.withAlphaComponent(0.4 + 0.6 * amount))
        }
    }

    /// The captured mouse pointer, tip at the target; it gets knocked back on each hit.
    private func drawPunchedPointer(_ ctx: CGContext, jolt: CGFloat) {
        ctx.saveGState()
        ctx.translateBy(x: punchTarget.x + jolt * 1.6, y: punchTarget.y)
        ctx.rotate(by: -jolt * 0.18)
        let a = NSBezierPath()
        a.move(to: .zero)
        a.line(to: P(0, -16))
        a.line(to: P(3.6, -12.6))
        a.line(to: P(6.4, -18.6))
        a.line(to: P(9, -17.4))
        a.line(to: P(6.2, -11.6))
        a.line(to: P(11, -11.6))
        a.close()
        NSColor.black.setFill()
        a.fill()
        NSColor.white.setStroke()
        a.lineWidth = 1.2
        a.lineJoinStyle = .round
        a.stroke()
        ctx.restoreGState()
    }
}
