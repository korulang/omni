import MetalKit
import Cocoa

typealias Pair = SIMD2<Float>
struct Frame {
    var size = Pair(1120,720)
    var time: Float = 0, dt: Float = 0
    var start = Pair.zero, end = Pair.zero
    var gain: Float = 1
}

let gpu = MTLCreateSystemDefaultDevice()!
let queue = gpu.makeCommandQueue()!
let lib = try gpu.makeLibrary(source: String(contentsOfFile:"Opal.metal",encoding:.utf8), options:nil)
func pipeline(_ name:String, _ format:MTLPixelFormat) throws -> MTLRenderPipelineState {
    let desc = MTLRenderPipelineDescriptor()
    desc.vertexFunction = lib.makeFunction(name:"fullQuad")
    desc.fragmentFunction = lib.makeFunction(name:name)
    desc.colorAttachments[0].pixelFormat = format
    return try gpu.makeRenderPipelineState(descriptor:desc)
}
let paint = try pipeline("paint", .bgra8Unorm)
let flow = try pipeline("flow", .rgba16Float)
func texture(_ width:Int,_ height:Int,_ format:MTLPixelFormat) -> MTLTexture {
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat:format,width:width,height:height,mipmapped:false)
    d.usage = [.renderTarget,.shaderRead]
    d.storageMode = .shared
    return gpu.makeTexture(descriptor:d)!
}
var field = texture(512,320,.rgba16Float), next = texture(512,320,.rgba16Float)
var fresh = true
func drawFrame(_ frame:Frame, _ target:MTLTexture, _ drawable:CAMetalDrawable? = nil) {
    let cmd = queue.makeCommandBuffer()!
    var f = frame
    func pass(_ state:MTLRenderPipelineState,_ dst:MTLTexture) {
        let rp = MTLRenderPassDescriptor()
        rp.colorAttachments[0].texture = dst
        rp.colorAttachments[0].loadAction = .dontCare
        rp.colorAttachments[0].storeAction = .store
        let enc = cmd.makeRenderCommandEncoder(descriptor:rp)!
        enc.setRenderPipelineState(state)
        enc.setFragmentBytes(&f,length:MemoryLayout<Frame>.stride,index:0)
        enc.setFragmentTexture(field,index:0)
        enc.drawPrimitives(type:.triangle,vertexStart:0,vertexCount:3)
        enc.endEncoding()
    }
    if fresh { f.dt = -1; fresh = false }
    pass(flow,next)
    swap(&field,&next)
    pass(paint,target)
    if let drawable { cmd.present(drawable) }
    cmd.commit()
    if drawable == nil { cmd.waitUntilCompleted(); precondition(cmd.status == .completed) }
}
if CommandLine.arguments.contains("--test") {
    let target = texture(1120,720,.bgra8Unorm)
    var f = Frame()
    func save(_ name:String) throws {
        let img = CIImage(mtlTexture:target,options:[.colorSpace:CGColorSpace(name:CGColorSpace.sRGB)!])!.oriented(.downMirrored)
        try CIContext(mtlDevice:gpu).writePNGRepresentation(of:img,to:URL(fileURLWithPath:"/tmp/omni-opal-\(name).png"),format:.RGBA8,colorSpace:CGColorSpace(name:CGColorSpace.sRGB)!)
    }
    f.dt = 1/60; drawFrame(f,target); try save("new")
    func pixels() -> [UInt8] {
        var data = [UInt8](repeating:0,count:1120*720*4)
        target.getBytes(&data,bytesPerRow:1120*4,from:MTLRegionMake2D(0,0,1120,720),mipmapLevel:0)
        return data
    }
    let idle = pixels()
    var swept = idle
    func difference(_ a:[UInt8], _ b:[UInt8]) -> Double {
        var sum = 0
        for i in stride(from:0,to:a.count,by:17) { sum += abs(Int(a[i])-Int(b[i])) }
        return Double(sum*17)/Double(a.count)
    }
    for i in 0..<180 {
        f.start = Pair(0.25+Float(min(i,20))*0.025,0.5)
        f.end = Pair(0.25+Float(min(i+1,20))*0.025,0.5)
        drawFrame(f,target)
        if [19,39,179].contains(i) {
            try save(String(i))
            let now = pixels(), delta = difference(now,idle)
            print("Frame",i,"mean channel change from rest",delta)
            if i == 19 { swept = now; precondition(delta > 1) }
            if i == 39 { precondition(delta > 1 && difference(now,swept) > 0.3) }
            if i == 179 { precondition(delta < 0.2) }
        }
    }
    exit(0)
}

final class Study: MTKView {
    var frameData = Frame()
    var lastTime = CACurrentMediaTime()
    var previous: Pair?
    var still = false, reported = false
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event:NSEvent) {
        switch event.charactersIgnoringModifiers {
        case " ": still.toggle()
        case "r": fresh = true; frameData.time = 0
        default: if event.keyCode == 53 { NSApp.terminate(nil) }
        }
    }
    override func draw(_ rect:NSRect) {
        guard let w = window, let drawable = currentDrawable else { return }
        let now = CACurrentMediaTime()
        frameData.dt = min(0.05,Float(now-lastTime))
        lastTime = now
        if !still { frameData.time += frameData.dt }
        frameData.size = Pair(Float(drawable.texture.width),Float(drawable.texture.height))
        let p = convert(w.mouseLocationOutsideOfEventStream,from:nil)
        let uv = Pair(Float(p.x/bounds.width),Float(isFlipped ? p.y/bounds.height : 1-p.y/bounds.height))
        let inside = bounds.contains(p) && w.isKeyWindow
        frameData.start = inside ? previous ?? uv : uv
        frameData.end = uv
        previous = inside ? uv : nil
        frameData.gain = NSEvent.pressedMouseButtons & 1 == 1 ? 2.2 : 1
        drawFrame(frameData,drawable.texture,drawable)
        if !reported {
            reported = true
            NSLog("Omni Metal frame %@, appearance %@", NSStringFromSize(drawableSize), w.effectiveAppearance.name.rawValue)
        }
    }
}
let app = NSApplication.shared
app.setActivationPolicy(.regular)
app.appearance = NSAppearance(named:.darkAqua)
let bounds = NSRect(x:0,y:0,width:1120,height:720)
let window = NSWindow(contentRect:bounds,styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
let study = Study(frame:bounds,device:gpu)
study.colorPixelFormat = .bgra8Unorm
study.colorspace = CGColorSpace(name:CGColorSpace.sRGB)
study.preferredFramesPerSecond = 60
window.backgroundColor = .black
window.contentView = study
window.title = "Omni   /   Opal      ·      Move to stir      ·      Drag for more      ·      Space freeze drift      ·      R reset"
window.center()
window.makeKeyAndOrderFront(nil)
window.makeFirstResponder(study)
let observer = NotificationCenter.default.addObserver(forName:NSWindow.willCloseNotification,object:window,queue:.main) { _ in NSApp.terminate(nil) }
app.activate(ignoringOtherApps:true)
app.run()
