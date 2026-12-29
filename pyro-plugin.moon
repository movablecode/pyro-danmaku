{
  name: "danmaku"
  version: "0.1.4"
  description: "pyro-danmaku — ACM-powered vertical danmaku shoot-'em-up game plugin for Pyro"
  author: "movablecode"
  min_pyro: "0.9.8"
  entry: "init.lua"
  vm: "main"
  standalone: true

  dependencies: {
    acm: ">=0.1.0"
  }

  activation: {
    on_command: {
      "danmaku:play"
    }
  }

  commands: {
    { id: "danmaku:play", desc: "Danmaku: Play Vertical Shooter (ACM)" }
  }

  permissions: {
    fs: true
  }
}
