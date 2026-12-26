import SwiftUI
import UIKit

struct MangaScene: Decodable {
    struct Asset: Decodable { let name: String; let x,y,w,h: Double }
    struct Label: Decodable { let text: String; let x,y,size: Double }
    struct Line: Decodable { let x1,y1,x2,y2: Double; let arrow: Bool }
    struct Dot: Decodable { let x,y,r: Double }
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
