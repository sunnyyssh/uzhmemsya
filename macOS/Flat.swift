import Foundation
import AppKit
import Darwin

let fm=FileManager.default
let home=NSHomeDirectory()
let executables=["/Applications","\(home)/Applications","\(home)/Downloads"].map { $0 + "/Godot.app/Contents/MacOS/Godot" }
func fail(_ text:String) -> Never {
    if CommandLine.arguments.contains("--selftest"){print(text);exit(1)}
    let _=NSApplication.shared
    let alert=NSAlert()
    alert.messageText="Ужмёмся"
    alert.informativeText=text
    alert.runModal()
    exit(1)
}
guard let exe=executables.first(where: {fm.isExecutableFile(atPath:$0)}) else {
    fail("Для запуска нужен Godot 4.7.2. Помести Godot.app в Программы или Загрузки.")
}
let path=Bundle.main.bundleURL.appendingPathComponent("Contents/Resources/Flat").path
guard fm.fileExists(atPath:path+"/project.godot") else {fail("В комплекте не нашлась папка проекта.")}
var args=[exe,"--path",path]
if CommandLine.arguments.contains("--selftest"){
    setenv("HOME",fm.temporaryDirectory.appendingPathComponent("FlatSmokeTest").path,1)
    args += ["--headless","--fixed-fps","60","--script","lease_check.gd","--quit-after","6000"]
}
var argv=args.map { strdup($0) } + [nil]
execv(exe,&argv)
fail("Не удалось запустить Godot. Открой project.godot в редакторе и нажми F5.")
