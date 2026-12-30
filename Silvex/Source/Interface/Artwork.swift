// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

/// The mark without its plate, for the Play page before the first session: one folded strip, whole and never cut off.
/// Dark metal, so a long title in front of it stays easy to read.
struct SilvexStrip: View {
    var body:some View {
        Canvas { context,size in
            // The strip fills 66 of the mark's 100 units across and 56 down.
            let u = min(size.width/66,size.height/56)
            func at(_ x:CGFloat,_ y:CGFloat) -> CGPoint { CGPoint(x:size.width/2+x*u,y:size.height/2+y*u) }
            var strip = Path()
            strip.addLines([at(25,-22),at(-12,-22),at(-23,-7),at(23,7),at(12,22),at(-25,22)])
            context.stroke(strip,with:.linearGradient(
                Gradient(stops:[.init(color:Color(rgb:0x7A7A80),location:0),.init(color:Color(rgb:0x38383C),location:0.60),
                                .init(color:Color(rgb:0x3D55E6),location:0.90)]),
                startPoint:at(6,-28),endPoint:at(-3,28)),style:StrokeStyle(lineWidth:11.5*u,lineCap:.butt,lineJoin:.miter,miterLimit:3))
        }
    }
}

// An angular S folded from one strip of metal.
struct SilvexMark: View {
    var body: some View {
        Canvas { context,size in
            let u = size.width/100
            let points = [(75,28),(38,28),(27,43),(73,57),(62,72),(25,72)].map { CGPoint(x:$0.0*u,y:$0.1*u) }
            let plate = Path(roundedRect:CGRect(origin:.zero,size:size),cornerRadius:23*u,style:.continuous)
            context.fill(plate,with:.linearGradient(Gradient(colors:[Color(rgb:0x3A3A38),Color(rgb:0x111110)]),
                                                    startPoint:.zero,endPoint:CGPoint(x:0,y:size.height)))
            context.stroke(plate,with:.color(.white.opacity(0.14)),lineWidth:1.2*u)
            var strip = Path()
            strip.addLines(points)
            context.stroke(strip,with:.linearGradient(
                Gradient(stops:[.init(color:.white,location:0),.init(color:Color(rgb:0xC4C2BA),location:0.55),
                                .init(color:Color(rgb:0x4A63F0),location:0.86)]),
                startPoint:CGPoint(x:60*u,y:26*u),endPoint:CGPoint(x:36*u,y:76*u)),
                           style:StrokeStyle(lineWidth:11.5*u,lineCap:.butt,lineJoin:.miter,miterLimit:3))
        }.aspectRatio(1,contentMode:.fit).accessibilityHidden(true)
    }
}
