# Fundos variados do segundo andar — plano

Spec em [spec.md](spec.md).

1. Implementação delegada ao `gpt-6-luna` com raciocínio xhigh pelo Codex CLI 0.170.0, conforme o `AGENTS.md`. Foi pedido `service_tier="fast"`; a CLI aceita a opção, mas a saída não confirma o nível aplicado.
2. A implementação cria três scripts Lua, renderiza no Aseprite, confere as prévias e integra a seleção no runtime.
3. O agente principal confere as artes, importa no Godot e registra o resultado.

Implementação curta (artes e seleção): sem revisão externa, conforme o `AGENTS.md`. Testes no Godot só se o usuário pedir.
