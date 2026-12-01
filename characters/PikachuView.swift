// PikachuView.swift  —  "Kitty Chasing Your Mouse"
// A Pikachu drawn in the same "kitty units" as KittyView (origin = between the feet,
// 1 unit ≈ 1.25 px), subclassing CharacterView with its own pose drawing logic.
//
// Art style: bright yellow body with black-tipped ears, red cheeks, brown stripe,
// wavy lightning-bolt tail — kawaii Pikachu in various poses.
//
// Poses supported by drawRunner / drawSit / drawSleep (same skeleton as KittyView):
//   • run      — eager run, head slightly forward with eyes wide, tail pumping
//   • hold     — standing pose with pointer caught in the mouth
//   • sit      — classic kawaii sit: front paws tucked, big shiny eyes up
//   • sleep    — curled into a tight "P" shape, breathing gently

import Cocoa

// MARK: Palette (picked by eye from kawaii illustrations + reference files)

private let pikYellow   = NSColor(srgbRed: 0.929, green: 0.827, blue: 0.349, alpha: 1)        // body color
private let pikPine  = NSColor(srgbRed: 0.137, green: 0.231, blue: 0.349, alpha: 1)         // dark ear tips
private let pikBrown = NSColor(srgbRed: 0.529, green: 0.365, blue: 0.098, alpha: 1)         // stripe + mouth
private let pikRose  = NSColor(srgbRed: 0.933, green: 0.349, blue: 0.349, alpha: 1)         // cheek blush
private let pikLine  = NSColor(srgbRed: 0.176, green: 0.063, blue: 0.027, alpha: 1)          // outline
private let pikCream = NSColor(srgbRed: 1.000, green: 0.945, blue: 0.816, alpha: 1)          // belly / snout
private let pikBlush = NSColor(srgbRed: 0.898, green: 0.298, blue: 0.317, alpha: 1)          // cheek glow

final class PikachuView: CharacterView {

    // MARK: Palette

    var outlineColor: NSColor { pikLine }
    
    // MARK: - Running / waddling / standing with pointer in mouth
    
    override func drawRunner(_ ctx: CGContext, holding: Bool) {
        let biting = holding && showPointer
        let g: CGFloat = holding ? 0 : gait
        let b = abs(sin(phase)) * 3 * g
        
        // Lightning-bolt tail pumping with each step
        let lash = biting ? sin(time * 12) * 4 : sin(phase) * 2.5 * g + sin(time * 5)
        drawLightningTail(ctx, a: P(-18, 16 + b), c1: P(-30, 8 + b), c2: P(22 + lash, 38), width: 6.5)
        
        // Legs: front pair moves opposite to back pair
        func leg(_ x: CGFloat, _ off: CGFloat, far: Bool) {
            let a = sin(phase + off) * 0.9 * g
            let lift = max(0, cos(phase + off)) * 3 * g
            let hip = P(x, 8 + b)
            let paw = P(x + sin(a) * 7.5, 8 + b - cos(a) * 7.5 + lift)
            let col = far ? pikRose : NSColor(srgbRed: 0.929, green: 0.706, blue: 0.349, alpha: 1)
            stub(hip, paw, width: 4.6, color: col)
            blob(ctx, paw, 3.5, 2.6, fill: col)
        }
        leg(3, .pi * 0.4, far: true)   // back left (dark rose when lifted)
        leg(-12, .pi * 1.3, far: true)  // back right
        leg(7, 0, far: false)           // front right (bright yellow)
        leg(-20, .pi * 0.9, far: false) // front left
        
        // Body — bean shape, bright yellow with brown stripe running up the back
        let body = NSBezierPath(ovalIn: NSRect(x: -28, y: 4 + b, width: 40, height: 22))
        pikYellow.setFill()
        body.fill()
        inkStroke(body)
        
        // Brown stripe across the back (inset)
        let stripe = NSBezierPath()
        stripe.move(to: P(-3, -2 + b))
        stripe.curve(to: P(18, 22 + b), controlPoint1: P(-5, 9 + b), controlPoint2: P(10, 14 + b))
        stripe.line(to: P(18, 23.5 + b))
        stripe.line(to: P(-3, 3 + b))
        pikBrown.setFill()
        stripe.fill()
        pikLine.withAlphaComponent(0.6).setStroke()
        stripe.lineWidth = 0.7
        stripe.lineCapStyle = .butt
        stripe.stroke()
        
        // Head — head leans forward when running; when biting it tilts back slightly
        let tilt: CGFloat = biting ? sin(time * 25) * 0.06 : sin(phase) * 0.05 * g
        let mouth: CGFloat = biting ? 0.3 + 0.2 * sin(time * 18) : (g > 0.6 ? 0.3 : 0)
        drawPikHead(ctx, at: P(18, 27 + b), tilt: tilt, eyes: holding ? .happy : .open,
                    mouthOpen: mouth, pointer: biting, fangs: biting)
    }
    
    // MARK: - Sitting and watching (upright kawaii pose with big eyes)
    
    override func drawSit(_ ctx: CGContext) {
        let wag = sin(time * 3)
        
        // Tail wiggling — lightning bolt shape pointing right
        drawLightningTail(ctx, a: P(14, 5), c1: P(28 + wag * 1.2, 4), c2: P(24 + wag * 2, 24), width: 6.5)
        
        // Body — taller bean shape with open bottom for the front paws
        let body = NSBezierPath()
        body.move(to: P(-14, 27))
        body.curve(to: P(-15.5, 3), controlPoint1: P(-18, 16), controlPoint2: P(-18, 9))
        body.curve(to: P(-11, 0),   controlPoint1: P(-15.5, 1), controlPoint2: P(-13, 0))
        body.line(to: P(12, 0))
        body.curve(to: P(15.5, 3),  controlPoint1: P(14.2, 0),   controlPoint2: P(15.5, 1))
        body.curve(to: P(15, 27),   controlPoint1: P(20, 8),     controlPoint2: P(18, 19))
        pikYellow.setFill()
        body.fill()
        inkStroke(body)
        
        // Belly patch — pale cream crescent
        let belly = NSBezierPath()
        belly.move(to: P(-12, 23))
        belly.curve(to: P(10, 5),   controlPoint1: P(-14, 14),   controlPoint2: P(0, 10))
        belly.line(to: P(10, 0))
        belly.line(to: P(-12, 0))
        pikCream.setFill()
        belly.fill()
        
        // Front paws — short legs tucked under the chest with little toe details
        let frontPaw = NSBezierPath()
        frontPaw.move(to: P(-6.8, 14));   frontPaw.curve(to: P(-4.6, 1.2),  controlPoint1: P(-7.4, 10),  controlPoint2: P(-5.8, 5))
        frontPaw.move(to: P(9.4, 15.2));  frontPaw.curve(to: P(7.8, 2.4),   controlPoint1: P(9.6, 11),  controlPoint2: P(8.6, 5))
        inkStroke(frontPaw, 1.3)
        
        // Toe lines on the paws
        for cx in [-8, 10] {
            blob(ctx, P(CGFloat(cx), 2.5), 4.3, 3.0, fill: pikYellow)
            for dx in [-1.6, 0, 1.6] {
                line(P(CGFloat(cx) + dx - 0.3, 3.8), P(CGFloat(cx) + dx + 0.3, 1.6), width: 0.7, color: pikLine.withAlphaComponent(0.8))
            }
        }
        
        // Head — upright, eyes looking up (kawaii icon posture)
        let blink = time.truncatingRemainder(dividingBy: 3.4) > 3.25
        let eyes: Eyes = blink ? .sleepy : .open
        drawPikHead(ctx, at: P(0, 41 + lookUp * 1.5), tilt: sin(time * 0.9) * 0.05 * (1 - lookUp),
                    eyes: eyes, mouthOpen: mouthOpen, pointer: false)
    }
    
    // MARK: - Curled up asleep (tight "P" shape with closed eyes and Z's)
    
    override func drawSleep(_ ctx: CGContext) {
        let breath = sin(time * 1.8) * 0.04
        let ry = 12.5 * (1 + breath)
        
        // Body — compact oval
        let body = NSBezierPath(ovalIn: NSRect(x: -32, y: 0.5, width: 54, height: ry * 2))
        pikYellow.setFill()
        body.fill()
        inkStroke(body)
        
        // Tail wrapped around the front — dark at base, yellow tip
        drawLightningTail(ctx, a: P(-28, 10), c1: P(-24, -4), c2: P(16, -5), width: 6.5)
        
        // Head resting on top — eyes closed, mouth relaxed
        drawPikHead(ctx, at: P(22, 18), tilt: -0.12, eyes: .sleepy, mouthOpen: 0)
    }
    
    // MARK: - Drawing helpers -------------------------------------------------
    
    /// Lightning-bolt tail: two-curve zigzag with a spike tip (drawn unmirrored so the
    /// lightning always looks like it's going away from Pikachu).
    /// 
    /// When `holding` is true, the bolt straightens out slightly; otherwise it pumps
    /// with each step of the walk.
    private func drawLightningTail(_ ctx: CGContext, a: CGPoint, c1: CGPoint, c2: CGPoint, width w: CGFloat) {
        let path = NSBezierPath()
        path.move(to: a)
        
        // First curve — downward bend
        path.curve(to: c1, controlPoint1: CGPoint(x: (a.x + c1.x) * 0.5, y: (a.y + c1.y) * 0.5),
                   controlPoint2: CGPoint(x: (a.x + c1.x) * 0.1, y: (a.y + c1.y) * 0.1))
        
        // Zigzag: control points are on opposite sides so the middle curve creates the
        // lightning-bolt "kink" in the tail
        let mid = CGPoint(x: c1.x + c2.x - a.x, y: c1.y + c2.y - a.y)
        path.curve(to: c2, controlPoint1: mid, controlPoint2: mid)
        
        // Spike tip — the lightning bolt point
        path.line(to: CGPoint(x: c2.x + 6, y: c2.y))
        path.line(to: c2)
        path.lineCapStyle = .round
        
        // Outline (dark brown)
        path.lineWidth = w + lineW * 3
        pikLine.setStroke()
        path.stroke()
        
        // Bright yellow core
        path.lineWidth = w
        pikYellow.setStroke()
        path.stroke()
    }
    
    /// Kawaii Pikachu head. Centre of the head is `c`; mouth is ~9.2 units below it.
    /// 
    /// Distinct from the kitty head: pointed ears, brown stripe between them,
    /// big round black eyes with yellow sclera and pink cheeks.
    private func drawPikHead(_ ctx: CGContext, at c: CGPoint, tilt: CGFloat, eyes: Eyes,
                            mouthOpen: CGFloat, pointer: Bool = false, fangs: Bool = false) {
        ctx.saveGState()
        ctx.translateBy(x: c.x, y: c.y)
        ctx.rotate(by: tilt)
        
        // ─── Silhouette ─────────────────────────────────────────────────────
        // Head + pointed ears in one continuous outline (the ear tips are dark).
        let shape = NSBezierPath()
        shape.move(to: P(-16.5, -9))
        shape.curve(to: P(-18.5, 14), controlPoint1: P(-20, -6), controlPoint2: P(-19, 7))
        
        // Left ear (pointed tip with dark pine patch)
        shape.line(to: P(-21.6, 13))
        shape.line(to: P(-25.4, -8))
        shape.line(to: P(-18.0, -10))
        
        // Cheek + mouth area
        shape.curve(to: P(24, -7), controlPoint1: P(19, 5), controlPoint2: P(24, -0.5))
        shape.line(to: P(28.8, -20.4))
        shape.curve(to: P(17.6, -12), controlPoint1: P(24.4, -20), controlPoint2: P(21.2, -16))
        
        // Right ear (pointy)
        shape.line(to: P(21.6, 13))
        shape.line(to: P(25.4, -8))
        shape.line(to: P(18, -10))
        shape.line(to: P(20.7, -2.7))
        shape.curve(to: P(16.5, -9), controlPoint1: P(22, -3.5), controlPoint2: P(20.4, -6))
        shape.close()
        
        pikYellow.setFill()
        shape.fill()
        
        // ─── Brown stripe down the middle ─────────────────────────────────────
        let stripe = NSBezierPath()
        stripe.move(to: P(-18, 2))
        stripe.curve(to: P(18, 14), controlPoint1: P(-4, 9), controlPoint2: P(6, 9))
        stripe.line(to: P(18, -24))
        stripe.line(to: P(-18, -24))
        stripe.close()
        pikBrown.setFill()
        stripe.fill()
        
        // ─── Red cheeks (big round blushes) ──────────────────────────────────
        for ex in [-13.5, 13.5] {
            blob(ctx, P(ex, -3), 6.5, 5.0, fill: pikRose)
        }
        
        // ─── Eyes ─────────────────────────────────────────────────────────────
        let pupilCol = NSColor(srgbRed: 0.176, green: 0.063, blue: 0.027, alpha: 1)
        for ex in [-14.0, 14.0] {
            let ey = -6.0
            
            // Eye white (big oval) — yellow sclera for the kawaii look
            let ew = NSBezierPath(ovalIn: NSRect(x: ex - 3.6, y: ey - 3.7, width: 7.2, height: 7.4))
            pikYellow.setFill()
            ew.fill()
            pikLine.withAlphaComponent(0.8).setStroke()
            ew.lineWidth = 1.0
            ew.stroke()
            
            // Pupil — big dark oval
            let pupil = NSBezierPath(ovalIn: NSRect(x: ex - 2.0, y: ey - 2.6, width: 4.0, height: 5.2))
            pupilCol.setFill()
            pupil.fill()
            
            // Sparkle
            blob(ctx, P(ex + 1.5, ey - 0.8), 1.1, 1.1, fill: NSColor.white)
        }
        
        // ─── Nose (small triangle) ─────────────────────────────────────────────
        let nose = NSBezierPath()
        nose.move(to: P(-2.0, -3.7))
        nose.line(to: P(2.0, -3.7))
        nose.line(to: P(0, -5.6))
        nose.close()
        pikBrown.setFill()
        nose.fill()
        
        // ─── Mouth ─────────────────────────────────────────────────────────────
        if mouthOpen > 0.05 {
            // Open mouth — brown oval
            let ry = 0.8 + 3.6 * mouthOpen
            let m = NSBezierPath(ovalIn: NSRect(x: -3.3, y: -9.6 - ry, width: 6.6, height: ry * 2))
            pikBrown.setFill()
            m.fill()
        } else {
            // Closed mouth — two curved lines meeting at the point
            let m = NSBezierPath()
            m.move(to: P(-4.1, -7.4)); m.curve(to: P(0, -9.5), controlPoint1: P(-4.1, -12), controlPoint2: P(-0.2, -12))
            m.move(to: P(4.1, -7.4)); m.curve(to: P(0, -9.5), controlPoint1: P(4.1, -12), controlPoint2: P(0.2, -12))
            pikLine.withAlphaComponent(0.85).setStroke()
            m.lineWidth = 1.2
            m.stroke()
        }
        
        // ─── Pointer (mouse) in mouth ────────────────────────────────────────
        if pointer { drawPointer(ctx) }
        
        ctx.restoreGState()
    }
    
    /// Small mouse pointer drawn with a white outline.
    private func drawPointer(_ ctx: CGContext) {
        ctx.saveGState()
        ctx.translateBy(x: 0, y: -9.2)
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
