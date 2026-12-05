# backend/genesis

Modulos de referencia do hardware do Sega Mega Drive / Genesis.
Nenhum deles depende de outros arquivos do projeto (exceto GenesisPad, que usa `FlxG.keys`).

| Pasta | Arquivo | Funcao |
|---|---|---|
| (raiz) | `GenesisSpecs` | Clocks, resolucoes, memorias, limites de sprite, audio |
| `palette/` | `GenesisColor` | Cor de 9 bits, niveis reais do DAC (normal/shadow/highlight) |
| `palette/` | `GenesisPalette` | CRAM 4x16, ajuste de imagem para a paleta |
| `video/` | `VDPTiming` | Linhas, quadro, VBlank |
| `video/` | `FramePacer` | Passo fixo de 59.92 Hz / 49.70 Hz |
| `video/` | `SpriteLimiter` | Limites de sprites por quadro e por linha |
| `region/` | `GenesisRegion` | NTSC-J / NTSC-U / PAL, registrador de versao |
| `rom/` | `GenesisRomHeader` | Cabecalho da ROM e checksum |
| `memory/` | `GenesisMemoryMap` | Mapa de enderecos do 68000 |
| `input/` | `GenesisPad` | Controle de 3/6 botoes |

Copie a pasta para `source/funkin/backend/genesis/` (o pacote e `backend.genesis`).
