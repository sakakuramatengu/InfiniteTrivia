import SwiftUI

enum MathDiagramRenderer {
    static func draw(_ kind: String, item: Int, in c: GraphicsContext) {
        func line(_ pts: [(Double,Double)], closed: Bool = false) {
            guard let first = pts.first else { return }
            var p = Path(); p.move(to: CGPoint(x:first.0,y:first.1))
            for (x,y) in pts.dropFirst() { p.addLine(to:CGPoint(x:x,y:y)) }
            if closed { p.closeSubpath() }
            c.stroke(p,with:.color(.white),lineWidth:0.8)
        }
        func circle(_ x:Double,_ y:Double,_ r:Double, filled:Bool = false) {
            let p = Path(ellipseIn:CGRect(x:x-r,y:y-r,width:2*r,height:2*r))
            if filled { c.fill(p,with:.color(.white)) } else { c.stroke(p,with:.color(.white),lineWidth:0.8) }
        }
        func label(_ t:String,_ x:Double,_ y:Double,_ size:Double = 5) {
            c.draw(Text(t).font(.system(size:size)).foregroundColor(.white),at:CGPoint(x:x,y:y))
        }
        func axes() { line([(10,8),(10,88),(96,88)]) }
        func graph(_ f:(Double)->Double) { axes(); line((0...80).map { i in let x=Double(i)/80; return (10+85*x,88-75*f(x)) }) }
        func rect(_ x:Double,_ y:Double,_ w:Double,_ h:Double) { line([(x,y),(x+w,y),(x+w,y+h),(x,y+h)],closed:true) }
        switch kind {
        case "formula":
            let formulas:[Int:String] = [1:"0.999… = 1",6:"a ÷ 0：定義されない",12:"48 = 18×2 + 12",13:"gcd(a,b) × lcm(a,b) = ab",15:"2ᵖ − 1",20:"0! = 1",25:"a⁰ = 1 (a ≠ 0)",26:"a⁻ⁿ = 1/aⁿ",27:"log₂ 8 = 3",30:"1.2 × 0.8 = 0.96",90:"300000 = 3 × 10⁵",91:"10¹⁰⁰",92:"∞ ≠ 実数",97:"eⁱπ + 1 = 0"]
            label(formulas[item] ?? "",50,50,7)
        case "number_line":
            line([(5,50),(95,50)]); for i in 0...8 { let x=10+10*Double(i); line([(x,47),(x,53)]); label(String(i-4),x,61) }
            if item == 24 { line([(50,40),(80,40)]); label("距離 3",65,33) }
            else if item == 5 { label("(−2) × (−3) = 6",50,25,7) }
            else if item == 58 { label("1, 3, 5, 8, 9 → 5",50,25,7) }
            else if item == 68 { label("n ↔ 2n",50,25,7) }
            else { label(item == 14 ? "(3,5), (11,13)" : item == 4 ? "1：素数ではない" : "2, 3, 5, 7, 11, …",50,25,6) }
        case "number_grid":
            let values:[Int:[String]] = [7:["729","7+2+9","18","9×2"],8:["0","1","4","5","6","9"],69:["0.123…","0.456…","0.789…","対角線"],71:["1","0","1","1","= 11"],72:["1111","= F"],84:["8","1","6","3","5","7","4","9","2"],98:["1","2","3","4","5","6"]]
            let v=values[item] ?? []; let cols=item == 84 || item == 98 ? 3 : 2
            for (i,t) in v.enumerated() { let x=12+Double(i%cols)*25; let y=18+Double(i/cols)*20; rect(x,y,25,20); label(t,x+12.5,y+10) }
        case "dot_triangle", "dot_square":
            for r in 0..<4 { for j in 0..<(kind == "dot_square" ? 4 : r+1) { circle(30+Double(j)*12+(kind == "dot_triangle" ? Double(3-r)*6 : 0),25+Double(r)*12,2.8,filled:true) } }
            if item == 9 { label("1 + 2 + 3 = 6",50,85,7) }
        case "cube_scale":
            for (x,y,s) in [(12.0,45.0,20.0),(50.0,30.0,35.0)] { rect(x,y,s,s); line([(x,y),(x+8,y-8),(x+s+8,y-8),(x+s+8,y+s-8),(x+s,y+s)]); line([(x+s,y),(x+s+8,y-8)]) }
            label(item == 10 ? "1³+12³ = 9³+10³" : item == 39 ? "V − E + F = 2" : "2³ = 8",50,87,6)
        case "fibonacci_tiles":
            rect(10,10,48,48); rect(58,10,30,30); rect(58,40,18,18); rect(76,40,12,12); label("1, 1, 2, 3, 5, 8…",50,80,6)
        case "circle", "circle_sectors", "sphere":
            circle(50,46,32); line([(50,46),(82,46)]); label("r",65,42)
            if kind == "circle_sectors" { for i in 0..<8 { let a=Double(i)*Double.pi/4; line([(50,46),(50+32*cos(a),46+32*sin(a))]) } }
            if kind == "sphere" { c.stroke(Path(ellipseIn:CGRect(x:18,y:34,width:64,height:24)),with:.color(.white),lineWidth:0.8) }
            label(kind == "sphere" ? "4πr²" : kind == "circle_sectors" ? "πr²" : "π = C/d",50,87,7)
        case "right_triangle", "triangle_angles":
            line([(18,75),(80,75),(18,20)],closed:true); rect(18,67,8,8)
            label(item == 31 ? "90° + α + β = 180°" : item == 22 ? "1² + 1² = 2" : item == 46 ? "sin θ = 対辺 / 斜辺" : "a² + b² = c²",50,90,6)
        case "coordinate_plane":
            line([(5,50),(95,50)]); line([(50,5),(50,95)]); label("Re",90,56); label("Im",56,10); circle(50,25,2,filled:true); label("i",57,25)
        case "graph_exponential": graph { (pow(2,4*$0)-1)/15 }; label("y = 2ˣ",65,15,6)
        case "similar_shapes": line([(10,70),(35,70),(10,45)],closed:true); line([(45,70),(95,70),(45,20)],closed:true); label("2倍 → 面積4倍",50,88,6)
        case "hex_tiling":
            for (x,y) in [(50.0,50.0),(27,50),(73,50),(38.5,30),(61.5,30),(38.5,70),(61.5,70)] { line((0..<6).map { i in let a=(Double(i)*60+30)*Double.pi/180; return (x+13*cos(a),y+13*sin(a)) },closed:true) }
        case "golden_rectangle": rect(10,25,80,49.44); rect(10,25,49.44,49.44); label("1 : 1.618…",50,85,7)
        case "graph_parabola": graph { 4*pow($0-0.5,2) }; label("y = x²",50,12,6)
        case "ellipse":
            c.stroke(Path(ellipseIn:CGRect(x:8,y:24,width:84,height:52)),with:.color(.white),lineWidth:0.8); let f=sqrt(42.0*42-26.0*26); circle(50-f,50,2,filled:true); circle(50+f,50,2,filled:true); line([(50-f,50),(50,24),(50+f,50)])
        case "graph_convergence": graph { x in 0.5+0.35*cos(30*x)/(1+8*x) }; label(item == 96 ? "(1+1/n)ⁿ → e（概念図）" : "平均の安定（概念図）",50,8,5)
        case "bar_chart":
            axes(); let v:[Double]=item == 57 ? [12,15,14,13,70] : item == 59 ? [15,40,65,25,10] : [25,45,35,60]; for (i,h) in v.enumerated() { rect(15+Double(i)*15,88-h,10,h) }; label("例示データ",55,8)
        case "bell_curve": graph { exp(-pow(($0-0.5)*5,2)/2) }; label("平均",52,95)
        case "scatter_plot": axes(); for i in 0..<18 { let x=15+Double(i)*4; let y=75-Double(i)*3+Double((i*17)%23)-11; circle(x,y,1.5,filled:true) }
        case "pascal_triangle":
            var row=[1]; for r in 0..<6 { for (j,v) in row.enumerated() { label(String(v),50+Double(j)*12-Double(r)*6,12+Double(r)*14) }; row=([0]+row).enumerated().map { i,v in v+(i<row.count ? row[i]:0) } }
        case "venn_diagram": circle(37,50,28); circle(63,50,28); label("A",22,50); label("B",78,50); label("A∩B",50,50)
        case "qr_pattern":
            for r in 0..<15 { for j in 0..<15 where (r*7+j*11+r*j)%5<2 { rect(12+Double(j)*5,8+Double(r)*5,4,4) } }; label("模式図・読取不可",50,92)
        case "network_graph":
            let pts=[(15.0,50.0),(40.0,20.0),(80.0,25.0),(85.0,75.0),(40.0,80.0)]; for (a,b) in [(0,1),(1,2),(2,3),(3,4),(4,0),(1,4)] { line([pts[a],pts[b]]) }; for (i,p) in pts.enumerated() { circle(p.0,p.1,3,filled:true); label(String(i+1),p.0,p.1-7) }
        case "sudoku_grid":
            for i in 0...9 { let v=9+Double(i)*9; line([(9,v),(90,v)]); line([(v,9),(v,90)]) }; for i in [0,3,6,9] { let v=9+Double(i)*9; line([(9,v+0.6),(90,v+0.6)]); line([(v+0.6,9),(v+0.6,90)]) }; label("5",13.5,13.5); label("3",22.5,13.5)
        case "graph_tangent", "graph_area":
            graph { $0*$0 }; if kind == "graph_tangent" { line([(28,92),(90,37)]) } else { for i in 1...8 { let x=Double(i)/10; rect(10+85*x,88-75*x*x,8,75*x*x) } }
        case "vector_arrows":
            line([(15,80),(75,25),(63,29)]); line([(75,25),(72,38)]); label("v",45,45,8)
        default: break
        }
    }
}
