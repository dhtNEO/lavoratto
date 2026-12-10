# Lavoratto Fragrances (macOS Nativo)

![Lavoratto Fragrances — Tela Hoje no Modo Claro](docs/screenshots/01-hoje-claro.png)

Aplicativo nativo para macOS em **Swift 6 + SwiftUI + SwiftData + Swift Charts**, desenhado sob medida para a **Lavoratto Fragrances** (perfumes, home sprays, difusores, velas e kits artesanais).

Feito para quem trabalha no próprio ritmo e não quer lidar com planilhas ou ERPs complicados: fluxos guiados por **máquinas de estado** passo a passo, estética editorial de perfumaria, modo claro e escuro, e cálculo automático de custo real por item, estoque, despesas e lucro.

---

## Sumário

- [Tour Visual (Telas do Aplicativo)](#-tour-visual-telas-do-aplicativo)
- [Principais Funcionalidades](#-principais-funcionalidades)
- [Como Baixar e Instalar (`.dmg`)](#-como-baixar-e-instalar-dmg)
- [Como Gerar um Release no GitHub](#-como-gerar-um-release-no-github)
- [Desenvolvimento Local & Testes](#-desenvolvimento-local--testes)
- [Arquitetura do Projeto](#-arquitetura-do-projeto)

---

## 📸 Tour Visual (Telas do Aplicativo)

### 1. Hoje — O Ateliê no Dia a Dia (Claro & Escuro)
Resumo em uma frase do que entrou, lucrou e saiu, atalhos guiados passo a passo (*Registrar Venda*, *Anotar Compra*, *Criar ou Precificar Produto*), acesso rápido ao **Caderninho de Clientes**, ao **Ritual de Sexta-feira (2 min)** e alternância instantânea entre **Modo Claro** e **Modo Escuro**.

| Modo Claro | Modo Escuro |
| :---: | :---: |
| ![Tela Hoje — Modo Claro](docs/screenshots/01-hoje-claro.png) | ![Tela Hoje — Modo Escuro](docs/screenshots/02-hoje-escuro.png) |

---

### 2. Produtos — Fórmulas Modulares, Fotos & Coleções
Monte a base de cada produto uma única vez e troque essência, frasco, caixa ou rótulo em segundos. Veja o custo real com margem de perda, taxa de cartão e margem alvo, envie o **orçamento pronto para WhatsApp**, organize **Kits** e acompanhe o ponto de equilíbrio das suas **Coleções**.

![Tela Produtos — Fórmulas, Foto Editorial e Custo Real](docs/screenshots/03-produtos.png)

---

### 3. Prateleira — Insumos, Itens Parados & Pronta-Entrega
Controle o estoque em ml, gramas e unidades, identifique automaticamente insumos e produtos parados há 30+ dias, receba sugestões criativas de **"O que dá pra fazer com o que já tem?"** sem gastar nada novo, simule compras em maior volume e faça **Desapego na Pronta-Entrega** sabendo o preço mínimo sem prejuízo.

![Tela Prateleira — Insumos, Alertas e Sugestões Criativas](docs/screenshots/04-prateleira.png)

---

### 4. Dinheiro — Faturamento, Lucro Real, Caixa & Verba Criativa
Três números diretos ao ponto — **Entrou em Vendas**, **Lucro Real** e **Livre no Caixa** — acompanhados de gráfico mensal, controle de **Verba Criativa** (para equilibrar compras de novidades sem apertar o caixa), despesas, amostras/brindes e exportação CSV.

![Tela Dinheiro — KPIs, Gráfico e Verba Criativa](docs/screenshots/05-dinheiro.png)

---

### 5. Preferências Nativas do macOS (`⌘,`)
Acessível tanto pelo menu **Lavoratto Fragrances → Ajustes… (`⌘,`)** quanto pelo rodapé da barra lateral. Permite ajustar aparência (Claro / Escuro / Sistema), padrões de perda/taxa/margem, teto de Verba Criativa, lembrete semanal no Mac, restaurar catálogo de exemplo ou começar do zero com guia de 2 minutos.

![Janela Nativa de Preferências (⌘,)](docs/screenshots/06-preferencias.png)

---

## ✨ Principais Funcionalidades

- **Fluxos guiados por Máquinas de Estado**: *Registrar Venda*, *Anotar Compra* (com conversão automática de pacote/litro/kg para unidade base), *Criar/Precificar Produto* e *Montar Kit* com uma pergunta por etapa.
- **Fotos 100% opcionais e sem poluição**: clique na foto, arraste do Finder/Fotos ou cole direto com `⌘V` (ideal para fotos enviadas no WhatsApp Web). Imagens são comprimidas automaticamente e salvas com `@Attribute(.externalStorage)`. Sem foto, aparece o ícone editorial da fragrância.
- **Edição e cancelamento seguros**: editar ou cancelar uma venda ou compra estorna e recalcula automaticamente o estoque de insumos, pronta-entrega e custo médio ponderado (`InventoryReversalEngine`).
- **Caderninho Leve de Clientes + Repetir Pedido em 1 Clique**: descobre automaticamente o aroma favorito de cada cliente e permite clicar em **"Vender igual de novo"** ou enviar convite personalizado no WhatsApp.
- **Ritual de 2 Minutos da Sexta-feira**: notificação semanal gentil do macOS abrindo um checklist curto para fechar a semana sem esquecer nenhuma venda ou despesa.
- **Onboarding "Começar do Zero"**: ao limpar os dados de exemplo, abre um guia acolhedor de 2 minutos para cadastrar o carro-chefe da marca e já enxergar custo real e lucro na hora.

---

## ⬇️ Como Baixar e Instalar (`.dmg`)

1. Acesse a página de releases:
   **[https://github.com/dhtNEO/lavoratto/releases/latest](https://github.com/dhtNEO/lavoratto/releases/latest)**
2. Baixe o arquivo **`Lavoratto-Fragrances-v1.0.0.dmg`** (ou a versão mais recente).
3. Dê um duplo clique no `.dmg` e arraste **Lavoratto Fragrances** para a pasta **Applications (Aplicativos)**.
4. Na **primeira abertura** no macOS (como o app ainda não possui certificado pago de Developer ID da Apple):
   - Abra **Ajustes do Sistema → Privacidade e Segurança**, role até o final e clique em **Abrir Mesmo Assim**.

📖 **Passo a passo ilustrado em texto completo:** veja o **[Guia de Release e Instalação (.dmg)](docs/RELEASE_GUIDE.md)**.

---

## 🚀 Como Gerar um Release no GitHub

### Opção 1 — Automática (Tag + GitHub Actions)
O workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) roda os testes e publica automaticamente o `.dmg` + `.sha256` em Releases quando uma tag `v*` é enviada:

```bash
git tag v1.0.0
git push origin v1.0.0
```

### Opção 2 — Manual no Mac
```bash
chmod +x scripts/build-app.sh scripts/build-dmg.sh
./scripts/build-dmg.sh 1.0.0
# Gera build/Lavoratto-Fragrances-v1.0.0.dmg e build/Lavoratto-Fragrances-v1.0.0.dmg.sha256
```

Consulte detalhes completos (incluindo GitHub CLI e interface web) em [docs/RELEASE_GUIDE.md](docs/RELEASE_GUIDE.md).

---

## 🛠️ Desenvolvimento Local & Testes

Requisitos: **macOS 15+** e **Xcode / Swift 6.0+**.

```bash
# Rodar suíte de testes de domínio (20 testes em LavorattoCoreTests)
swift test

# Compilar e gerar o pacote build/Lavoratto Fragrances.app
./scripts/build-app.sh
open "build/Lavoratto Fragrances.app"

# Gerar o instalador .dmg assinado localmente
./scripts/build-dmg.sh 1.0.0

# Regenerar os prints da documentação em docs/screenshots/
LAVORATTO_EXPORT_SCREENSHOTS="$(pwd)/docs/screenshots" \
  "build/Lavoratto Fragrances.app/Contents/MacOS/LavorattoFragrances"
```

*(Nota: em ambientes com cache restrito, exporte `TMPDIR=/tmp CLANG_MODULE_CACHE_PATH=/tmp/clang-cache` e passe `--disable-sandbox` ao `swift test` — os scripts em `scripts/` já fazem isso automaticamente.)*

---

## 🧩 Arquitetura do Projeto

- `Sources/LavorattoCore`: camada de domínio pura, modelos SwiftData (`Ingredient`, `ProductFormula`, `FormulaItem`, `ReadyStockItem`, `ProductCollection`, `OrderRecord`, `PurchaseRecord`, `ExpenseRecord`, `SampleUsageRecord`, `AtelierSettings`), máquinas de estado (`WorkflowStateMachines.swift`) e motores financeiros/estoque (`PricingEngine`, `FinancialCalculator`, `InventoryReversalEngine`, `ShelfAdvisor`, `VolumeSimulator`, `CollectionTracker`, `CustomerNotebook`, `ExportService`).
- `Sources/LavorattoFragrances`: interface nativa macOS SwiftUI, identidade visual editorial (`AtelierTheme`, `AtelierBrandIdentity`, `AtelierControls`, `AtelierIcons`), cena nativa `Settings` (`⌘,`), `ScreenshotExporter` e recursos gráficos gerados em `Resources/Images`.
- `Tests/LavorattoCoreTests`: 20 testes automatizados cobrindo precificação, conversão de unidades, custo médio ponderado, estorno de estoque, kits, prateleira, fluxo semanal, clientes e persistência SwiftData.
- `scripts/`: geração programática do ícone `AppIcon.icns`, empacotamento `.app` (`build-app.sh`) e geração/verificação do `.dmg` (`build-dmg.sh`).
