# G5 OS

Sistema automotivo customizado para a multimídia Android de um Volkswagen Gol G5, feito do zero com Flutter.

Ele substitui a interface original por um painel escuro, com letras grandes e botões fáceis de acertar com o carro em movimento.

---

## Funcionalidades (v1.0)

**Painel (tela inicial)**
- Relógio ao vivo (24 h ou 12 h), cidade e data por extenso
- Atalhos grandes para Música, Mapas, Carro e Configurações
- Mini player com a música atual
- Aviso quando a troca de óleo está perto ou atrasada

**Música**
- Importa arquivos de áudio do aparelho ou de um pendrive (mp3, m4a, aac, flac, wav, ogg, opus)
- Os arquivos são copiados para o armazenamento do app, então continuam tocando depois de reiniciar
- Artista e título lidos do nome do arquivo (`Artista - Título.mp3`); dá para editar
- Player com anterior/próxima, aleatório, repetir (todas / uma) e barra de progresso
- Favoritas, mais tocadas, busca e playlists (criar, renomear, reordenar, apagar)

**Mapas**
- Abre o Google Maps ou o Waze, conforme a sua escolha
- Busca de destino e atalhos para Casa e Trabalho (o endereço é pedido no primeiro toque)

**Carro**
- Hodômetro (digitado manualmente)
- Controle da troca de óleo: última troca, próxima troca, intervalo configurável e status
- Tempo desde que o sistema ligou

**Configurações**
- Relógio 24 h, manter a tela ligada, cidade exibida, aplicativo de mapas e endereços salvos

Tudo fica salvo no aparelho; não precisa de internet, a não ser para a navegação.

---

## Instalação na multimídia

Requisitos: Android 9+ (API 28), tela em modo paisagem.

```bash
flutter build apk --release
# APK em build/app/outputs/flutter-apk/app-release.apk
```

Para um APK menor, gere um por arquitetura (`flutter build apk --release --split-per-abi`) e instale o `armeabi-v7a` ou o `arm64-v8a`, de acordo com o processador da central.

Copie o APK para um pendrive, abra-o na multimídia e permita a instalação de fontes desconhecidas.

**Usar como tela inicial:** o app (instalado com o nome *Gol*) se registra como launcher. Ao apertar o botão Home, o Android pergunta qual tela inicial usar; escolha *Gol* e *Sempre*. Para voltar ao launcher original, limpe os padrões do Gol em Configurações do Android › Apps.

> O APK de release ainda é assinado com a chave de debug. Isso basta para instalar por pendrive, mas não para publicar em loja.

---

## Desenvolvimento

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Estrutura de `lib/`:

| Pasta | Conteúdo |
|---|---|
| `entity/` | Faixa e playlist (com serialização JSON) |
| `repository/` | Persistência em `shared_preferences` |
| `service/` | Biblioteca, playlists, player (`just_audio`), configurações, veículo, navegação |
| `screens/` | Painel, Música, Mapas, Carro, Configurações |
| `widgets/` | Componentes compartilhados (mini player, botões grandes, diálogos) |
| `core/` | Tema e formatação |

---

## Próximos passos

- OBD-II via Bluetooth para ler hodômetro, rotação, temperatura e consumo de verdade
- Clima atual no painel
- Tocar música em segundo plano com controles na notificação

---

## Nota

Projeto experimental de uso pessoal, sem interferir em sistemas críticos do veículo.
