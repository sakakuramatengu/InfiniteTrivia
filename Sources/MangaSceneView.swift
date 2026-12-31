import SwiftUI
import UIKit

struct MangaScene: Decodable {
    struct Asset: Decodable { let name: String; let x,y,w,h: Double }
    struct Label: Decodable { let text: String; let x,y,size: Double }
    struct Line: Decodable { let x1,y1,x2,y2: Double; let arrow: Bool }
    struct Dot: Decodable { let x,y,r: Double }
    struct Diagram: Decodable { let kind: String; let x,y,w,h: Double; let angle: Double?; let item: Int? }
    let diagrams: [Diagram]?
    let assets: [Asset]
    let labels: [Label]
    let lines: [Line]
    let dots: [Dot]
    var isAvailable: Bool { assets.allSatisfy { MangaSceneStore.image($0.name) != nil } }
}
enum MangaSceneStore {
    static let scenes: [String: MangaScene] = {
        guard let url = Bundle.main.url(forResource: "TriviaScenes", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [:] }
        return (try? JSONDecoder().decode([String: MangaScene].self, from: data)) ?? [:]
    }()
    private static let cache = NSCache<NSString, UIImage>()
    static func image(_ name: String) -> UIImage? {
        if let image = cache.object(forKey: name as NSString) { return image }
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "MangaAssets"),
              let image = UIImage(contentsOfFile: url.path) else { return nil }
        cache.countLimit = 40
        cache.setObject(image, forKey: name as NSString)
        return image
    }
}
struct MangaSceneView: View {
    let scene: MangaScene
    @State private var expanded = false
    private var artwork: some View {
        Canvas { context, size in
            let s = min(size.width / 900, size.height / 520)
            let ox = (size.width - 900*s)/2, oy = (size.height - 520*s)/2
            func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: ox+CGFloat(x)*s, y: oy+CGFloat(y)*s) }
            context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.black))
            for i in 0..<180 {
                let p = point(Double((i*137+19)%900), Double((i*79+31)%520))
                let r = CGFloat(i%3+1)*s*0.45
                context.fill(Path(ellipseIn: CGRect(x:p.x,y:p.y,width:r,height:r)), with: .color(.white.opacity(0.4)))
            }
            for line in scene.lines {
                let p = point(line.x1,line.y1), q = point(line.x2,line.y2)
                var path = Path(); path.move(to:p); path.addLine(to:q)
                context.stroke(path, with: .color(.white.opacity(0.75)), style: StrokeStyle(lineWidth: 2*s, dash: line.arrow ? [] : [6*s,5*s]))
                if line.arrow {
                    let angle = atan2(q.y-p.y,q.x-p.x)
                    var tip = Path(); tip.move(to:q)
                    tip.addLine(to: CGPoint(x:q.x-14*s*cos(angle-0.45),y:q.y-14*s*sin(angle-0.45)))
                    tip.move(to:q); tip.addLine(to: CGPoint(x:q.x-14*s*cos(angle+0.45),y:q.y-14*s*sin(angle+0.45)))
                    context.stroke(tip, with: .color(.white), lineWidth: 3*s)
                }
            }
            for asset in scene.assets {
                guard let image = MangaSceneStore.image(asset.name) else { continue }
                let p = point(asset.x,asset.y)
                let w = CGFloat(asset.w)*s, h = CGFloat(asset.h)*s
                let fit = min(w/image.size.width,h/image.size.height)
                let iw = image.size.width*fit, ih = image.size.height*fit
                context.draw(Image(uiImage:image), in: CGRect(x:p.x+(w-iw)/2,y:p.y+(h-ih)/2,width:iw,height:ih))
            }
            for dot in scene.dots {
                let p = point(dot.x,dot.y), r = CGFloat(dot.r)*s
                let shape = Path(ellipseIn:CGRect(x:p.x-r,y:p.y-r,width:2*r,height:2*r))
                context.fill(shape,with:.color(.gray))
                context.stroke(shape,with:.color(.white),lineWidth:s)
            }
            for d in scene.diagrams ?? [] {
                var c = context
                let origin = point(d.x,d.y)
                c.translateBy(x: origin.x, y: origin.y)
                c.scaleBy(x: CGFloat(d.w)*s/100, y: CGFloat(d.h)*s/100)
                DiagramRenderer.draw(d.kind, angle: d.angle ?? 0, item: d.item ?? 0, in: c)
            }
            for label in scene.labels {
                context.draw(Text(label.text).font(.system(size:CGFloat(label.size)*s,weight:.bold)).foregroundColor(.white), at:point(label.x,label.y))
            }
        }.aspectRatio(900.0/520.0,contentMode:.fit)
    }
    var body: some View {
        Button { expanded = true } label: { artwork }
            .buttonStyle(.plain)
            .accessibilityLabel("雑学の合成イラストを拡大")
            .sheet(isPresented:$expanded) {
                VStack { Button("閉じる") { expanded = false }.padding(); artwork }
            }
    }
}

private enum DiagramRenderer {
    static func draw(_ kind: String, angle: Double, item: Int, in c: GraphicsContext) {
        let ink = Color.white.opacity(0.85)
        func stroke(_ p: Path, dashed: Bool = false) {
            c.stroke(p, with: .color(ink), style: StrokeStyle(lineWidth: 1.2, lineCap: .round, dash: dashed ? [3, 3] : []))
        }
        func line(_ a: CGPoint, _ b: CGPoint, arrow: Bool = false) {
            var p = Path(); p.move(to: a); p.addLine(to: b)
            if arrow {
                let t = atan2(b.y-a.y,b.x-a.x)
                for offset in [-0.5,0.5] {
                    p.move(to: b)
                    p.addLine(to: CGPoint(x:b.x-5*cos(t+offset),y:b.y-5*sin(t+offset)))
                }
            }
            stroke(p)
        }
        func curve(_ a: CGPoint, _ b: CGPoint, _ u: CGPoint, _ v: CGPoint) {
            var p = Path(); p.move(to:a); p.addCurve(to:b,control1:u,control2:v); stroke(p)
        }
        switch kind {
        case "orbit":
            stroke(Path(ellipseIn:CGRect(x:3,y:22,width:94,height:56)), dashed:true)
            line(CGPoint(x:55,y:22),CGPoint(x:70,y:25),arrow:true)
        case "rotation":
            var p = Path(); p.addArc(center:CGPoint(x:50,y:50),radius:40,startAngle:.degrees(20),endAngle:.degrees(320),clockwise:false); stroke(p)
            line(CGPoint(x:76,y:17),CGPoint(x:81,y:24),arrow:true)
        case "axis":
            let a = angle * Double.pi / 180
            let dx = 45*sin(a), dy = 45*cos(a)
            var p = Path(); p.move(to:CGPoint(x:50,y:3)); p.addLine(to:CGPoint(x:50,y:97)); stroke(p,dashed:true)
            line(CGPoint(x:50-dx,y:50+dy),CGPoint(x:50+dx,y:50-dy),arrow:true)
        case "rays":
            for y in [20.0,50.0,80.0] { line(CGPoint(x:2,y:y),CGPoint(x:98,y:y),arrow:true) }
        case "shadow":
            var p = Path(); p.move(to:CGPoint(x:0,y:10)); p.addLine(to:CGPoint(x:100,y:50)); p.addLine(to:CGPoint(x:0,y:90)); p.closeSubpath()
            c.fill(p,with:.color(.black.opacity(0.7))); stroke(p,dashed:true)
        case "magnetic":
            for r in [18.0,30.0,45.0] {
                curve(CGPoint(x:50,y:5),CGPoint(x:50,y:95),CGPoint(x:50-r*1.5,y:5),CGPoint(x:50-r*1.5,y:95))
                curve(CGPoint(x:50,y:5),CGPoint(x:50,y:95),CGPoint(x:50+r*1.5,y:5),CGPoint(x:50+r*1.5,y:95))
            }
        case "wave":
            var p = Path()
            for i in 0...100 { let x = Double(i); let y = 50+25*sin(x*Double.pi/20); if i == 0 { p.move(to:CGPoint(x:x,y:y)) } else { p.addLine(to:CGPoint(x:x,y:y)) } }; stroke(p)
        case "spectrum":
            let colors: [Color] = [.purple,.blue,.cyan,.green,.yellow,.orange,.red]
            for (i,color) in colors.enumerated() { c.fill(Path(CGRect(x:Double(i)*14,y:25,width:14,height:50)),with:.color(color)) }
        case "compare":
            line(CGPoint(x:5,y:50),CGPoint(x:95,y:50),arrow:true)
            line(CGPoint(x:95,y:50),CGPoint(x:5,y:50),arrow:true)
            for x in [5.0,95.0] { line(CGPoint(x:x,y:30),CGPoint(x:x,y:70)) }
        case "gravity":
            for i in 0...6 {
                let y = Double(i)*15+5
                curve(CGPoint(x:0,y:y),CGPoint(x:100,y:y),CGPoint(x:35,y:y+20),CGPoint(x:65,y:y+20))
                let x = Double(i)*15+5
                curve(CGPoint(x:x,y:0),CGPoint(x:x,y:100),CGPoint(x:x+(50-x)*0.5,y:35),CGPoint(x:x+(50-x)*0.5,y:65))
            }
        case "heat":
            for x in [20.0,50.0,80.0] { curve(CGPoint(x:x,y:95),CGPoint(x:x,y:5),CGPoint(x:x-20,y:65),CGPoint(x:x+20,y:35)) }
        case "water":
            for (x,y,r) in [(30.0,45.0,18.0),(70.0,25.0,10.0),(70.0,75.0,14.0)] {
                let p = Path(ellipseIn:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
                c.fill(p,with:.color(.white.opacity(0.22))); stroke(p)
            }
        default: MathDiagramRenderer.draw(kind, item: item, in: c)
        }
    }
}
