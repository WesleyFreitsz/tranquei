# Tranquei

App para quem sai de casa e fica na dúvida: tranquei a porta? peguei a chave? a janela ficou aberta e os gatos podem sair?

A dúvida nasce porque trancar a porta é automático e a memória não grava. O Tranquei faz duas coisas:

1. **Na porta**, cada item é um gesto que não dá para fazer sem prestar atenção: girar a chave, puxar a janela, arrastar a carteira para o bolso, tocar em cada gato que ficou dentro. Leva uns 20 segundos.
2. **Na rua**, o botão "Tô na dúvida" mostra o que você conferiu, com a hora de cada gesto e a foto, se tiver tirado.

O que você pulou aparece como pulado. O app não afirma nada que você não confirmou.

![Quadro de chaves, janela, fechadura, gatos e a resposta da dúvida](docs/telas.webp)

## A decisão que vale contar

Um registro velho que parece novo é pior do que não ter registro. Por isso a resposta não é uma consulta ao banco: é uma função pura (`app/lib/doubt/doubt_answer.dart`) que recebe a última saída, a hora de agora e a última vez que o celular percebeu você se afastando. Conferiu de manhã, voltou, saiu de novo à tarde sem conferir? A resposta é "Você saiu às 13h02 sem conferir", e não "Você conferiu tudo".

O lembrete de saída, a expiração das fotos e a escolha da lista do dia seguem o mesmo caminho: Dart puro, sem tela e sem relógio escondido, com teste para cada regra.

Estado com `ChangeNotifier`: são poucas telas lendo o mesmo objeto, e ele já vem no Flutter.

## Privacidade

- Sem conta, sem servidor, sem medição de uso. O manifesto Android retira a permissão de internet da versão final; na de depuração ela existe porque o Flutter precisa dela.
- Só a última saída fica gravada. As fotos ficam na pasta privada do app e se apagam depois de 1, 3 ou 7 dias.
- A localização é opcional, tem explicação antes do pedido de permissão e a posição da casa não sai do aparelho.

## Pastas

- `app/`: o aplicativo em Flutter.
- `web/`: a prévia em Angular 22 e Three.js, para experimentar no navegador. Uma casinha em 3D ao lado de um celular: cada gesto no celular mexe na casa, e na resposta da dúvida só acende o que foi conferido.

## Rodar

O app precisa do Flutter 3.50.4.

```sh
cd app
flutter pub get
flutter run
```

Testes: `flutter test`. Não há variável de ambiente.

O GitHub Actions confere formatação, análise e testes e gera o APK de depuração. Em cada execução do fluxo `app` ficam dois artefatos: `tranquei-apk-debug` e `telas`, com uma imagem de cada tela nos dois temas.

### Prévia no navegador

Precisa do Node 22.

```sh
cd web
npm ci
npm start
```

Abre em http://localhost:4204. A regra da conferência e da resposta é a mesma do app, portada para TypeScript com os mesmos casos de teste (`npm test`). A prévia tem uma lista só e nada fica gravado: fotos, lembrete de saída e ajustes existem apenas no app. Sem WebGL a casa aparece desenhada em SVG, com os mesmos estados.

## Limites conhecidos

- O aviso ao se afastar de casa depende do sistema. O Android pode demorar alguns minutos para perceber a saída, sinal ruim pode gerar aviso à toa e alguns fabricantes matam tarefas em segundo plano. Isso ainda não foi medido em aparelho de verdade.
- O aviso por horário não pede a permissão de alarme exato, então também pode atrasar alguns minutos. Ele é agendado para 14 dias e renovado cada vez que o app abre.
- No Android as fotos vencidas saem sozinhas, com o app fechado. No iPhone saem quando o app é aberto.
- O projeto iOS está configurado, mas ainda não foi compilado nem testado.
- Widget de tela inicial e atalho para "Tô na dúvida" ficaram para depois.

## Pacotes e licenças

| Pacote | Para quê | Licença |
|---|---|---|
| `material_ui` | base de widgets do Flutter | BSD-3 |
| `sqflite` | banco local | BSD-2 |
| `native_geofence` | perceber a saída de casa | MIT |
| `geolocator` | posição da casa, uma vez | MIT |
| `flutter_local_notifications`, `timezone` | lembretes | BSD-3, BSD-2 |
| `image_picker` | foto pela câmera do sistema | Apache-2.0 e BSD-3 |
| `workmanager` | apagar fotos vencidas | MIT |
| `path`, `path_provider` | pasta privada das fotos | BSD-3 |
| `@angular/*`, `three` | prévia no navegador | MIT |

Fontes Sansita e Atkinson Hyperlegible, com as licenças em `app/assets/fonts`; na prévia elas vêm do `@fontsource`. O app lista as licenças de tudo em Ajustes. Entre as dependências indiretas, só três saem do grupo BSD, MIT e Apache: `dbus`, `geoclue` e `gsettings`, MPL-2.0, usadas pelos pacotes apenas no Linux.

Projeto de portfólio, sem fins comerciais.
