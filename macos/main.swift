import AppKit
import WebKit

final class UkeleleOefenkamer: NSObject, NSApplicationDelegate, WKNavigationDelegate {
    var window: NSWindow!
    var view: WKWebView!
    let testing = CommandLine.arguments.contains("--test")
    func applicationDidFinishLaunching(_ notification: Notification) {
        let bar = NSMenu()
        func menu(_ title: String, _ actions: [(String, Selector, String)]) {
            let m = NSMenu(title:title)
            let item = NSMenuItem()
            bar.addItem(item)
            item.submenu = m
            for (name, action, key) in actions {
                let button = m.addItem(withTitle:name,action:action,keyEquivalent:key)
                if action == #selector(NSWindow.toggleFullScreen(_:)) { button.keyEquivalentModifierMask = [.control,.command] }
            }
        }
        menu("Ukelele Oefenkamer", [("About Ukelele Oefenkamer", #selector(NSApplication.orderFrontStandardAboutPanel(_:)), ""),
             ("Hide Ukelele Oefenkamer", #selector(NSApplication.hide(_:)), "h"),
             ("Quit Ukelele Oefenkamer", #selector(NSApplication.terminate(_:)), "q")])
        menu("Edit", [("Copy", #selector(NSText.copy(_:)), "c"), ("Paste", #selector(NSText.paste(_:)), "v"),
                      ("Select All", #selector(NSText.selectAll(_:)), "a")])
        let actions = NSMenu(title:"Play")
        let root = NSMenuItem()
        bar.addItem(root)
        root.submenu = actions
        for (title,action,key) in [("Strum Down","down",""),("Strum Up","up",""),("Toggle Rhythm","rhythm","r"),("Practice Melody","practice","p"),("Listen","listen","l"),("Stop All","stop","s")] {
            let item = actions.addItem(withTitle:title,action:#selector(play(_:)),keyEquivalent:key)
            item.representedObject = action
            item.target = self
        }
        menu("Window", [("Minimize", #selector(NSWindow.performMiniaturize(_:)), "m"),
             ("Zoom", #selector(NSWindow.performZoom(_:)), ""),
             ("Toggle Full Screen", #selector(NSWindow.toggleFullScreen(_:)), "f"),
             ("Close", #selector(NSWindow.performClose(_:)), "w")])
        NSApp.mainMenu = bar
        let size = NSScreen.main?.visibleFrame.size ?? NSSize(width:1120,height:850)
        window = NSWindow(contentRect:NSRect(x:0,y:0,width:min(1120,size.width-40),height:min(930,size.height-65)),
                          styleMask:[.titled,.closable,.miniaturizable,.resizable], backing:.buffered,defer:false)
        window.minSize = NSSize(width:650,height:520)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named:.aqua)
        window.title = "Ukelele Oefenkamer"
        window.center()
        window.setFrameAutosaveName("UkeleleOefenkamerMain")
        let config = WKWebViewConfiguration()
        config.mediaTypesRequiringUserActionForPlayback = []
        if testing {
            config.websiteDataStore = .nonPersistent()
            config.userContentController.addUserScript(WKUserScript(source:"window.ukeTesting=true",injectionTime:.atDocumentStart,forMainFrameOnly:true))
        }
        view = WKWebView(frame:window.contentView!.bounds,configuration:config)
        view.navigationDelegate = self
        view.underPageBackgroundColor = .white
        window.contentView = view
        let resources = Bundle.main.resourceURL!
        view.loadFileURL(resources.appendingPathComponent("index.html"),allowingReadAccessTo:resources)
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps:true)
        if testing { DispatchQueue.main.asyncAfter(deadline:.now()+12) { exit(2) } }
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication) -> Bool { true }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let url = action.request.url, url.isFileURL { decisionHandler(.allow); return }
        if action.navigationType == .linkActivated, let url = action.request.url,
           url.scheme == "https", url.host == "urbantechmonk.gumroad.com" { NSWorkspace.shared.open(url) }
        decisionHandler(.cancel)
    }
    @objc func play(_ sender:NSMenuItem) {
        guard let action = sender.representedObject as? String else { return }
        view.callAsyncJavaScript("window.ukeAction(action)",arguments:["action":action],in:nil,in:.page)
        window.makeFirstResponder(view)
    }
    func webView(_ webView:WKWebView,didFinish navigation:WKNavigation!) {
        guard testing else { return }
        view.callAsyncJavaScript("""
        ukeTest().audio();
        const {ctx,master,voices,cells,mel,MSONGS,placeSong,OPEN,getBuf,CH,PATS}=ukeTest();
        master.disconnect();
        const mute=ctx.createGain(),meter=ctx.createAnalyser();
        mute.gain.value=0;
        master.connect(meter).connect(mute).connect(ctx.destination);
        await ctx.resume();
        const pause=ms=>new Promise(r=>setTimeout(r,ms));
        function pointer(el,type,y=.5) {
          const rect=el.getBoundingClientRect();
          const clientX=rect.left+rect.width/2,clientY=rect.top+rect.height*y;
          const target=document.elementFromPoint(clientX,clientY);
          if(!el.contains(target))throw Error('Obstructed '+el.outerHTML.slice(0,75));
          target.dispatchEvent(new PointerEvent(type,{bubbles:true,cancelable:true,pointerType:'mouse',pointerId:45,button:0,clientX,clientY}));
        }
        const pad=document.getElementById('pad');
        pad.scrollIntoView({block:'center'});
        await pause(120);
        let signals=0;
        for(let i=0;i<4;i++){
          const prev=voices[i];
          pointer(pad,'pointerdown',(i+1)/5);pointer(pad,'pointerup');
          if(!voices[i]||prev===voices[i])throw Error('String '+i);
          await pause(90);
          const samples=new Float32Array(meter.fftSize);
          meter.getFloatTimeDomainData(samples);
          if(samples.some(x=>Math.abs(x)>.0001))signals++;
        }
        if(signals!==4)throw Error('Audio');
        function all(fn){
          const prev=voices.slice();fn();
          if(voices.some((v,i)=>v===prev[i]))throw Error('Strum');
        }
        const key=key=>document.body.dispatchEvent(new KeyboardEvent('keydown',{key,bubbles:true}));
        all(()=>{pointer(pad,'pointerdown',.05);pointer(pad,'pointermove',.96);pointer(pad,'pointerup',.96)});
        all(()=>key('ArrowDown'));all(()=>key('ArrowUp'));
        key(' ');if(!ukeTest().playing)throw Error('Rhythm');key('Escape');
        let frets=0;
        for(const [id,el] of Object.entries(cells)){
          const [i,f]=id.split(':').map(Number);
          el.scrollIntoView({block:'center',inline:'nearest'});
          await pause(20);
          const prev=voices[i];
          pointer(el,'pointerdown');pointer(el,'pointerup');
          if(voices[i]===prev||voices[i].src.buffer!==getBuf(OPEN[i]+f).b)throw Error('Fret '+id);
          frets++;
        }
        if(frets!==52)throw Error('Missing frets');
        ukeAction('practice');if(mel.mode!=='practice')throw Error('Practice');
        ukeAction('listen');if(mel.mode!=='listen')throw Error('Listen');
        key('Escape');if(mel.mode!=='idle'||ukeTest().playing)throw Error('Stop');
        return {signals,frets,chords:Object.keys(CH).length,patterns:PATS.length,songs:MSONGS.filter(placeSong).length};
        """, arguments:[:],in:nil,in:.page) { result in
            print(result)
            if case .failure = result {exit(1)}
            exit(0)
        }
    }
}
let app = NSApplication.shared
let delegate = UkeleleOefenkamer()
app.setActivationPolicy(.regular)
app.delegate = delegate
app.run()
