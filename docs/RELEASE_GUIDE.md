# Guia de Release no GitHub e Instalação via `.dmg` — Lavoratto Fragrances

Este guia explica as duas pontas da distribuição do **Lavoratto Fragrances** para macOS:

1. **Para quem desenvolve / publica**: como gerar o `.dmg` e publicar uma Release no GitHub.
2. **Para quem usa (dona da Lavoratto)**: como baixar o `.dmg`, instalar no Mac e abrir pela primeira vez.

---

## Parte 1 — Como lançar um Release no GitHub

O repositório já possui os scripts [build-app.sh](../scripts/build-app.sh), [build-dmg.sh](../scripts/build-dmg.sh) e o workflow automático [.github/workflows/release.yml](../.github/workflows/release.yml).

### Checklist antes de publicar
- [ ] Rodar os testes unitários (`swift test`).
- [ ] Garantir que o código novo já foi commitado na branch `main`.
- [ ] Definir o número da versão seguindo [Semantic Versioning](https://semver.org/) (ex.: `1.0.0`, `1.1.0`, `1.1.1`).

---

### Método A — Automático pelo GitHub Actions (recomendado)

Sempre que você cria e envia uma tag começando com `v` (como `v1.0.0`), o GitHub Actions compila o app em um Mac na nuvem (`macos-15`), roda `swift test`, gera o `.dmg` e publica a Release automaticamente com o instalador anexado.

1. Certifique-se de que suas alterações estão enviadas para `main`:
   ```bash
   git add .
   git commit -m "Lavoratto Fragrances v1.0.0"
   git push origin main
   ```
2. Crie a tag da versão e envie para o GitHub:
   ```bash
   git tag v1.0.0
   git push origin v1.0.0
   ```
3. Acompanhe a execução na aba **Actions** do repositório (`dhtNEO/lavoratto`).
4. Ao finalizar (~2–4 minutos), o release estará pronto em **Releases** com os arquivos:
   - `Lavoratto-Fragrances-v1.0.0.dmg`
   - `Lavoratto-Fragrances-v1.0.0.dmg.sha256`

> **Alternativa pela interface do GitHub:** também é possível ir em **Actions → Release macOS DMG → Run workflow**, informar a versão (ex.: `1.0.0`) e clicar em **Run workflow**.

---

### Método B — Gerar o `.dmg` localmente no seu Mac e subir manualmente

Se preferir gerar o instalador direto no seu Mac e subir na mão:

1. Dê permissão de execução aos scripts (apenas na primeira vez):
   ```bash
   chmod +x scripts/build-app.sh scripts/build-dmg.sh
   ```
2. Execute os testes e gere o `.dmg` com a versão desejada:
   ```bash
   swift test
   ./scripts/build-dmg.sh 1.0.0
   ```
   Os arquivos gerados ficam em:
   - `build/Lavoratto Fragrances.app`
   - `build/Lavoratto-Fragrances-v1.0.0.dmg`
   - `build/Lavoratto-Fragrances-v1.0.0.dmg.sha256`
3. Teste o `.dmg` localmente dando um duplo clique nele e verificando se a janela do disco abre com o ícone de **Lavoratto Fragrances.app** e o atalho para **Applications**.
4. Publique no GitHub:
   - **Via terminal com GitHub CLI (`gh`)**:
     ```bash
     gh release create v1.0.0 \
       build/Lavoratto-Fragrances-v1.0.0.dmg \
       build/Lavoratto-Fragrances-v1.0.0.dmg.sha256 \
       --title "Lavoratto Fragrances v1.0.0" \
       --notes "Primeira versão oficial do Lavoratto Fragrances para macOS."
     ```
   - **Ou pelo navegador**:
     1. Acesse `https://github.com/dhtNEO/lavoratto/releases` → **Draft a new release**.
     2. Em **Choose a tag**, digite `v1.0.0` e clique em **Create new tag**.
     3. Em **Release title**, coloque `Lavoratto Fragrances v1.0.0`.
     4. Arraste `Lavoratto-Fragrances-v1.0.0.dmg` e `Lavoratto-Fragrances-v1.0.0.dmg.sha256` para a área de anexos.
     5. Clique em **Publish release**.

### Nota sobre assinatura e notarização Apple (opcional)
Atualmente `build-app.sh` aplica assinatura local ad-hoc (`codesign --force --deep --sign -`), gratuita e imediata. Caso no futuro vocês queiram distribuir sem o aviso inicial de Gatekeeper no macOS, basta assinar com um certificado **Developer ID Application** pago do Apple Developer Program e rodar `xcrun notarytool submit` antes de criar a release.

---

## Parte 2 — Como baixar e instalar o `.dmg` no Mac (Guia para a usuária)

Envie o link direto da página de Releases para a dona da Lavoratto:

> **Link de download:** `https://github.com/dhtNEO/lavoratto/releases/latest`

### Passo 1 — Baixar o instalador
1. Abra o link acima no Safari ou Chrome.
2. Na seção **Assets** (no final da página da versão mais recente), clique em **`Lavoratto-Fragrances-v1.0.0.dmg`** (ou o número da versão atual).
3. Aguarde o download terminar na pasta **Downloads**.

### Passo 2 — Instalar na pasta Aplicativos
1. Dê um duplo clique no arquivo **`.dmg`** baixado.
2. Vai abrir uma janela do Finder mostrando o aplicativo **Lavoratto Fragrances** ao lado da pasta **Applications** (Aplicativos).
3. **Arraste** o ícone de **Lavoratto Fragrances** para cima da pasta **Applications**.
4. Depois de copiar, clique no botão de ejetar (**⏏**) ao lado de *Lavoratto Fragrances* na barra lateral do Finder e pode apagar o `.dmg` dos Downloads se quiser.

### Passo 3 — Primeira abertura no macOS (Gatekeeper)
Como o app é distribuído diretamente fora da Mac App Store sem conta paga da Apple, **apenas na primeira vez** que abrir o app o macOS pode mostrar uma mensagem dizendo que o desenvolvedor não pôde ser verificado.

Para liberar em 10 segundos:
1. Tente abrir **Lavoratto Fragrances** pela pasta **Aplicativos** (pode fechar o aviso clicando em **OK** ou **Concluído**).
2. Abra os **Ajustes do Sistema** (ícone de engrenagem no Dock ou menu ` → Ajustes do Sistema`).
3. Entre em **Privacidade e Segurança** na barra lateral esquerda.
4. Role até a parte de baixo da tela: vai aparecer *"Lavoratto Fragrances foi bloqueado para proteger seu Mac"*. Clique em **Abrir Mesmo Assim**.
5. Digite a senha do Mac (ou use o Touch ID) e pronto — das próximas vezes ele abre direto com um clique.

*(Alternativa para quem usa Terminal: `xattr -dr com.apple.quarantine "/Applications/Lavoratto Fragrances.app"`)*

### Passo 4 — Como atualizar para versões futuras sem perder nada
Todos os produtos, fórmulas, fotos, clientes, compras e vendas ficam salvos separados do `.app`, em:

```text
~/Library/Application Support/LavorattoFragrances/lavoratto.store
```

*(Observação: se havia dados salvos anteriormente como `LavorattoAtelie`, o app migra o banco automaticamente na primeira abertura.)*

Para atualizar: basta baixar o novo `.dmg`, arrastar o novo **Lavoratto Fragrances** para **Aplicativos** e escolher **Substituir** quando o macOS perguntar.
