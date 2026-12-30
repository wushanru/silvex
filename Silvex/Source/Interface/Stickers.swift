// SPDX-License-Identifier: GPL-3.0-or-later
import SwiftUI

enum StickerKind: CaseIterable { case pad, bolt, chip, save, puzzle, display, layers, cup, frames, star }

/// The drawing of a sticker. `flat`: all of it in white, which the cut-out rim is made of.
private struct StickerArt: View {
    let kind:StickerKind
    let size:CGFloat
    var flat = false
    private func tone(_ a:UInt32,_ b:UInt32) -> LinearGradient { LinearGradient(colors:flat ? [.white,.white]:[Color(rgb:a),Color(rgb:b)],startPoint:.top,endPoint:.bottom) }
    private func symbol(_ name:String,_ a:UInt32,_ b:UInt32,_ part:CGFloat) -> some View {
        Image(systemName:name).font(.system(size:size*part,weight:.bold)).foregroundStyle(tone(a,b))
    }
    private func word(_ text:String,_ part:CGFloat,_ color:UInt32) -> some View {
        Text(verbatim:text).font(.system(size:size*part,weight:.heavy,design:.rounded)).foregroundStyle(tone(color,color)).lineLimit(1).fixedSize()
    }
    var body:some View {
        let u = size/64
        switch kind {
        case .pad: symbol("gamecontroller.fill",0x9B7BFF,0x5B3BE0,0.78)
        case .bolt: symbol("bolt.fill",0xFFE14D,0xFF9F0A,0.84)
        case .chip:
            ZStack {
                ForEach(0..<4,id:\.self) { i in
                    let at = (CGFloat(i)-1.5)*11*u
                    Capsule().fill(tone(0xE3BE62,0xB98D33)).frame(width:4.5*u,height:60*u).offset(x:at)
                    Capsule().fill(tone(0xD6AE50,0xD6AE50)).frame(width:60*u,height:4.5*u).offset(y:at)
                }
                RoundedRectangle(cornerRadius:9*u,style:.continuous).fill(tone(0x34343A,0x0C0C0E)).frame(width:48*u,height:48*u)
                word(Hardware.chip.replacingOccurrences(of:"Apple ",with:"").components(separatedBy:" ")[0],0.30,0xFFFFFF)
            }
        case .save:
            ZStack(alignment:.top) {
                RoundedRectangle(cornerRadius:7*u,style:.continuous).fill(tone(0x43C7F4,0x1583D8)).frame(width:54*u,height:54*u)
                RoundedRectangle(cornerRadius:2*u).fill(tone(0xF3F6FA,0xD5DDE7)).frame(width:28*u,height:17*u)
                    .overlay(alignment:.trailing) { RoundedRectangle(cornerRadius:1*u).fill(tone(0x1B5F9C,0x1B5F9C)).frame(width:7*u,height:11*u).padding(.trailing,4*u) }
                RoundedRectangle(cornerRadius:3*u).fill(.white).frame(width:40*u,height:26*u).overlay(word(".svx",0.22,0x1569B0)).offset(y:23*u)
            }
        case .puzzle: symbol("puzzlepiece.extension.fill",0xFF7AB6,0xE0317F,0.80)
        case .display:
            VStack(spacing:0) {
                RoundedRectangle(cornerRadius:6*u,style:.continuous).fill(tone(0x2A2A2E,0x141416)).frame(width:62*u,height:41*u)
                    .overlay(RoundedRectangle(cornerRadius:3*u,style:.continuous).fill(LinearGradient(colors:flat ? [.white]:[Color(rgb:0xFF9A5A),Color(rgb:0xE2568C),Color(rgb:0x5670FF)],startPoint:.topLeading,endPoint:.bottomTrailing)).padding(4*u))
                Rectangle().fill(tone(0x8E8E93,0xC7C7CC)).frame(width:12*u,height:8*u)
                Capsule().fill(tone(0xD1D1D6,0xAEAEB2)).frame(width:28*u,height:4*u)
            }
        case .layers:
            ZStack {
                ForEach(0..<3,id:\.self) { i in
                    RoundedRectangle(cornerRadius:7*u,style:.continuous).fill(i == 0 ? tone(0x0B7A50,0x0B7A50):i == 1 ? tone(0x1BB47A,0x1BB47A):tone(0x7CF2C4,0x3AD99E))
                        .frame(width:38*u,height:38*u).rotationEffect(.degrees(45)).scaleEffect(y:0.56).offset(y:(1-CGFloat(i))*13*u)
                }
            }.frame(width:58*u,height:58*u)
        case .cup: symbol("cup.and.saucer.fill",0xFFC36B,0xE07B2B,0.76)
        case .frames:
            HStack(spacing:4*u) {
                ForEach(0..<4,id:\.self) { i in RoundedRectangle(cornerRadius:3*u).fill(i == 0 ? tone(0x5670FF,0x3448E0):tone(0xBAC5FF,0x8B9DFF)).frame(width:11*u,height:36*u) }
            }
        case .star: symbol("star.fill",0xFF7A6B,0xE5322B,0.80)
        }
    }
}

/// Cut out like a real one: the drawing, a white rim that follows its outline, and a short shadow on what it is stuck to.
/// Drawn here, so there is no picture file, and sharp at any size. Decoration only.
struct Sticker: View {
    let kind:StickerKind
    var size:CGFloat = 64
    var turn:Double = 0
    var body:some View {
        let rim = max(2.2,size*0.06)
        ZStack {
            // A white copy at every angle makes the rim.
            ForEach(0..<24,id:\.self) { i in
                let angle = Double(i)/24*2 * .pi
                StickerArt(kind:kind,size:size,flat:true).offset(x:cos(angle)*rim,y:sin(angle)*rim)
            }
            StickerArt(kind:kind,size:size)
        }.compositingGroup().shadow(color:.black.opacity(0.42),radius:rim*0.7,y:rim*0.55)
            .rotationEffect(.degrees(turn))
            .environment(\.layoutDirection,.leftToRight).accessibilityHidden(true)
    }
}

/// The lid of a MacBook, with the mark where the apple would be and stickers around it.
struct StickerLid: View {
    var width:CGFloat = 330
    private let places:[(StickerKind,CGFloat,CGFloat,CGFloat,Double)] = [
        (.pad,0.17,0.24,64,-12),(.bolt,0.385,0.20,36,14),(.puzzle,0.57,0.17,36,-12),(.display,0.80,0.24,58,8),
        (.save,0.14,0.69,54,10),(.layers,0.36,0.81,42,-6),(.frames,0.59,0.83,44,-7),(.chip,0.84,0.67,56,-9)]
    var body:some View {
        let height = width*0.655, shape = RoundedRectangle(cornerRadius:width*0.045,style:.continuous)
        VStack(spacing:0) {
            shape.fill(LinearGradient(colors:[Color(rgb:0x4B4C52),Color(rgb:0x2E2F34)],startPoint:.topLeading,endPoint:.bottomTrailing))
                .overlay(shape.strokeBorder(LinearGradient(colors:[.white.opacity(0.38),.white.opacity(0.06)],startPoint:.top,endPoint:.bottom)))
                .overlay { BrandStrip().frame(width:width*0.21,height:width*0.18) }
                .overlay {
                    ForEach(places.indices,id:\.self) { i in
                        let p = places[i]
                        Sticker(kind:p.0,size:p.3*width/330,turn:p.4).position(x:p.1*width,y:p.2*height)
                    }
                }.frame(width:width,height:height)
            UnevenRoundedRectangle(bottomLeadingRadius:6,bottomTrailingRadius:6,style:.continuous).fill(LinearGradient(colors:[Color(rgb:0x1B1B1E),Color(rgb:0x55565C)],startPoint:.top,endPoint:.bottom))
                .frame(width:width*0.95,height:6)
        }.environment(\.layoutDirection,.leftToRight).accessibilityHidden(true)
    }
}

/// The mark in its own light metal and blue, as on the icon.
struct BrandStrip: View {
    var body:some View {
        Canvas { context,size in
            let u = min(size.width/66,size.height/56)
            func at(_ x:CGFloat,_ y:CGFloat) -> CGPoint { CGPoint(x:size.width/2+x*u,y:size.height/2+y*u) }
            var strip = Path()
            strip.addLines([at(25,-22),at(-12,-22),at(-23,-7),at(23,7),at(12,22),at(-25,22)])
            context.stroke(strip,with:.linearGradient(
                Gradient(stops:[.init(color:.white,location:0),.init(color:Color(rgb:0xC4C2BA),location:0.55),.init(color:Color(rgb:0x4A63F0),location:0.86)]),
                startPoint:at(10,-24),endPoint:at(-14,26)),style:StrokeStyle(lineWidth:11.5*u,lineCap:.butt,lineJoin:.miter,miterLimit:3))
        }
    }
}

/// This Mac and this Silvex, at the top of Setup.
struct MacPanel: View {
    private func fact(_ name:String,_ value:String,own:Bool = false) -> some View {
        HStack(spacing:0) {
            (own ? Text(verbatim:name):Text(tr:name)).foregroundStyle(Color.soft).frame(width:88,alignment:.leading)
            Text(verbatim:value).fontWeight(.medium)
        }.font(.system(size:13)).accessibilityElement(children:.combine)
    }
    var body:some View {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        HStack(spacing:36) {
            VStack(alignment:.leading,spacing:0) {
                Text(verbatim:Hardware.model).font(.system(size:28,weight:.bold)).tracking(-0.6)
                Text(verbatim:"Silvex \(Dashboard.version)").font(.system(size:15,weight:.medium)).foregroundStyle(Color.soft).padding(.top,3).padding(.bottom,20)
                VStack(alignment:.leading,spacing:9) {
                    fact("Chip",Hardware.chip)
                    fact("Memory","\(Hardware.memory) GB")
                    fact("macOS","\(os.majorVersion).\(os.minorVersion)" + (os.patchVersion > 0 ? ".\(os.patchVersion)" : ""),own:true)
                }
            }
            Spacer(minLength:0)
            StickerLid(width:350)
        }.padding(.vertical,26).padding(.leading,30).padding(.trailing,26).card(22)
    }
}
