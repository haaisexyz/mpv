# mpv para Windows · alpha 0.0.1

Esta edição personaliza a interface do mpv com arquivos de configuração e scripts Lua. A numeração da edição é independente da versão do player.

## Instalação

1. Use o [mpv para Windows](https://mpv.io/installation/) com suporte a Lua. A versão testada foi a 0.42.0 de 64 bits.
2. Feche o player e faça uma cópia da pasta `portable_config` se ela já existir.
3. Baixe o [ZIP da configuração](https://github.com/haaisexyz/mpv/releases/download/v0.0.1-alpha/mpv-portable-config-0.0.1-alpha.zip). Extraia a pasta `portable_config` ao lado de `mpv.exe`. Confira se o caminho ficou `portable_config/mpv.conf`.
4. Para criar GIFs, disponibilize o [FFmpeg](https://ffmpeg.org/download.html) no PATH do Windows ou coloque `ffmpeg.exe` ao lado de `mpv.exe`. Use uma pasta com permissão de escrita.
5. Abra um vídeo e mova o mouse para exibir a barra. Aperte F2 para alternar entre os dois layouts.

O ZIP inclui os scripts e a configuração. Os executáveis do mpv e do FFmpeg são instalados separadamente. Para desfazer a instalação, feche o mpv, retire a pasta desta edição e restaure a cópia anterior.

## Controles

| Atalho | Ação |
| --- | --- |
| F2 | Alternar entre a HUD cinza com capítulos e os controles completos |
| F3 | Ajustar perfil de imagem, brilho, contraste, saturação, gama e suavização de faixas de cor |
| F4 | Abrir o editor de GIF com recorte, linha do tempo e prévia |
| F5 e F6 | Marcar início e fim para exportar um GIF diretamente |
| F7 | Cancelar a seleção |
| Roda do mouse ou 9 e 0 | Alterar o volume em 0,5 ponto percentual |
| Ctrl com a roda ou com 9 e 0 | Alterar o volume em 0,1 ponto percentual |

No F3, use **Salvar** para manter os ajustes ou **Esc** para descartá-los. O arquivo local de preferências é `portable_config/script-opts/imagem.json`.

## Criar um GIF

Com um vídeo local aberto, pressione **F4**. Arraste os cantos da moldura e as duas alças da linha do tempo. Escolha a resolução e a taxa de quadros. **Calcular** mede o tamanho do arquivo temporário. **Prévia** mostra o resultado em loop. **Salvar GIF** grava o arquivo ao lado de `mpv.exe`.

As miniaturas aparecem quando o intervalo visível é de até 60 segundos. A duração final segue a grade de quadros do GIF. O editor usa o vídeo de origem, sem áudio, legendas sobrepostas ou ajustes do painel F3.

## Créditos

O arquivo `portable_config/scripts/osc.lua` adapta os controles do mpv 0.42.0. O menu deriva do menu padrão dessa versão. Consulte [Copyright](Copyright) e [LICENSE.GPL](LICENSE.GPL) do mpv.
