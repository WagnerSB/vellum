# Vellum

> Caderno de campanha de D&D 5e com um mestre conduzido por Gemini.

O Vellum é um app de RPG solo. Você cria um personagem, e um mestre conduz a
história, pede rolagens, oferece objetos e mantém a ficha atualizada. A interface
imita um códice de cartógrafo, com papel, tinta e filetes. O oráculo ocupa uma
página noturna em tela cheia. Ficha e inventário ficam nas outras abas.

A IA narra e o código decide. O Gemini escreve a prosa e emite comandos
estruturados. Rolar dados, mover o inventário e atualizar a ficha são tarefas do
app.

## Visão geral

| Aspecto | Escolha |
|---|---|
| Plataformas | Android e Web |
| App | Flutter |
| Autenticação | Firebase Authentication (e-mail/senha e Google) |
| Banco | Cloud Firestore |
| IA | Gemini (`gemini-3.5-flash-lite` por padrão) |

## O que o app faz

- **Conta.** Entrar, criar conta com e-mail/senha e entrar com Google.
- **Campanhas.** Criar, listar em tempo real, abrir, editar título ou nome e
  excluir com confirmação.
- **Personagem.** 12 classes e 9 ascendências do SRD, compra de pontos (27
  pontos, base 8 a 15), bônus de ascendência e PV inicial pela classe.
- **Oráculo.** Abre a campanha, narra em streaming, pede rolagens, oferece
  objetos e aplica dano, cura, XP e subida de nível.
- **Inventário.** Itens entram pela história. Podem ser usados (gasta uma
  unidade e o oráculo narra) ou descartados.
- **Progressão.** O XP sobe o nível pela tabela do SRD. Nos níveis 4, 8, 12, 16
  e 19 ficam 2 pontos de atributo pendentes, com teto 20.

## Como se joga

1. **Nova campanha.** Informe nome do personagem, ascendência, classe e
   atributos. Cada opção traz uma divisa. **Ver todas** abre o catálogo, e
   **Ver** abre o verbete da escolha.
2. **Iniciar campanha.** O mestre escreve o mundo, quem você é, onde está e o
   objetivo imediato.
3. **Jogar.** Escreva o que o personagem faz, em texto livre. Não há categorias
   nem botão de dado.
4. **Rolagens.** Quando o desfecho é incerto, o oráculo para e pede um dado. O
   app rola, soma o modificador do atributo e devolve o resultado como fato
   consumado.
5. **Objetos.** Quando algo aparece, escolha **Pegar** ou **Deixar**. Usar um
   objeto acontece depois, na aba do inventário.
6. **Evoluir.** O XP vem do oráculo. A ficha sobe de nível sozinha e mostra o
   painel de melhoria quando há pontos pendentes.
7. **Persistência.** Conversa, ficha e inventário ficam no Firestore e continuam
   lá ao recarregar.

## Arquitetura

```
lib/
├── main.dart                inicializa Firebase e roda o app
├── app.dart                 MaterialApp e AuthGate
├── config.dart              chaves via --dart-define
├── firebase_options.dart    opções geradas pelo FlutterFire
├── data/
│   ├── srd.dart             classes, ascendências, progressão e cálculos
│   ├── srd_entries.dart     verbetes em prosa
│   └── store.dart           ponto único de acesso ao Firestore
├── models/                  campanha, personagem, rolagem, item e mensagem
├── services/                autenticação, Gemini, prompt, parser e texto
├── screens/                 capa, campanhas, formulário, ficha, oráculo e inventário
├── theme/                   cores, tipografia, papel e transições
└── widgets/                 abas, PV, glossário e confirmação
```

## O oráculo

O mestre escreve a narração e, no fim, linhas de comando entre colchetes duplos.

| Diretiva | Efeito |
|---|---|
| `[[ROLAR {"dado":20,"cd":15,"atributo":"DES","motivo":"..."}]]` | cria o cartão de rolagem |
| `[[ITEM {"nome":"...","qtd":1,"peso":0.5,"descricao":"..."}]]` | oferece um objeto |
| `[[PV {"delta":-5,"motivo":"..."}]]` | aplica dano ou cura |
| `[[XP {"valor":50,"motivo":"..."}]]` | soma experiência e sobe nível |

- **Parser tolerante.** `OracleReply` separa a prosa dos comandos, valida os valores e descarta diretivas malformadas sem quebrar a conversa.
- **Limites.** Uma rolagem, dois objetos e uma linha de PV por resposta. O dano vai até ±100, e o XP até 3000.
- **Rolagem no cliente.** O d20 é rolado no app. O modelo recebe o resultado pronto e narra a consequência.
- **Ofertas idempotentes.** O cartão some no primeiro toque, e o status (`pending`, `taken` ou `left`) fica gravado na mensagem.
- **Streaming.** O texto aparece enquanto chega, sem mostrar diretivas pela metade.
- **Contexto.** Ficha, inventário, título e as últimas 12 falas.
- **Ficha durante o jogo.** O PV fica entre 0 e o máximo. Com 0 PV o personagem fica inconsciente.

## Dados e segurança

As regras em `firestore.rules` dão acesso apenas ao dono e validam os campos no
servidor. Elas exigem título, nome, nível de 1 a 20, `hp` e `maxHp` inteiros,
quantidade de item e `createdAt` da mensagem. O texto de uma mensagem não pode
ser reescrito. Só `request` e `offers` mudam depois de criadas. Apagar uma
campanha remove itens e mensagens antes, porque o Firestore não exclui
subcoleções em cascata.

A chave do Gemini entra por `--dart-define` e não fica no repositório. Os arquivos de configuração do Firebase (`lib/firebase_options.dart` e `android/app/google-services.json`) trazem identificadores públicos do app. Quem protege os dados são as regras do Firestore e o Firebase Authentication.

O catálogo do SRD não vai para o banco. Classes, ascendências, tabela de
progressão e verbetes são constantes em `lib/data/`.

## Rodando

Pré-requisitos: Flutter com Dart 3.13.7 ou mais novo, projeto Firebase e chave da
API Gemini.

```powershell
flutter pub get
```

Crie o `.env.local` na raiz. O arquivo é ignorado pelo Git.

```ini
GEMINI_API_KEY=sua-chave-aqui
GOOGLE_WEB_CLIENT_ID=seu-client-id.apps.googleusercontent.com
# opcional
# GEMINI_MODEL=gemini-3.5-flash-lite
```

A opção `--dart-define-from-file` lê o `.env.local` e repassa os valores ao
build.

```powershell
# Chrome
flutter run -d chrome --dart-define-from-file=.env.local

# Chrome em porta fixa
flutter run -d chrome --web-port 8201 --dart-define-from-file=.env.local

# Emulador ou aparelho Android, escolha o dispositivo quando pedir
flutter run --dart-define-from-file=.env.local
```

No Android Studio, use em *Additional run args*:
`--dart-define-from-file=.env.local`. Sem a chave, a tela do oráculo avisa em vez
de quebrar.

Builds:

```powershell
flutter build web --release --dart-define-from-file=.env.local
flutter build apk --release --dart-define-from-file=.env.local
```

## Firebase

O projeto `vellum-8da95` já está configurado com apps Android e Web, Firestore em
`southamerica-east1` e provedores de e-mail/senha e Google ativos.

Publique as regras sempre que `firestore.rules` mudar:

```powershell
firebase deploy --only firestore:rules
```