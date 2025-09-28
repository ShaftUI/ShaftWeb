import JavaScriptKit
import Shaft
import ShaftWeb

func setup() {
    Shaft.backend = ShaftWebBackend(onCreateElement: { viewID in
        let document = JSObject.global.document
        return document.querySelector("canvas")
    })

    print("Hello, Web!")
}
