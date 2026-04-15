# ocorrencias_mapa

Aplicativo Flutter para visualizacao de ocorrencias em mapa, com abordagem offline-first.

O projeto foi estruturado para:

- persistir ocorrencias localmente;
- renderizar grandes volumes de pontos no mapa com clustering;
- manter cache de tiles para uso com conectividade limitada;
- orquestrar sincronizacao de ocorrencias pendentes em foreground e background.

## Estado atual do projeto

Implementado hoje:

- armazenamento local com Drift + SQLite;
- mapa com flutter_map e flutter_map_marker_cluster;
- seed local de massa de dados no primeiro load do mapa (quando banco esta vazio);
- sincronizacao com fila local e gateway fake para simular push;
- aquecimento e expiracao de cache de tiles;
- testes unitarios para componentes de cache de mapa.

Importante:

- neste momento, a sincronizacao usa gateway fake (sem backend real);
- a massa de 15k ocorrencias e focada em teste local de performance visual.

## Stack tecnica

- Flutter (Dart)
- flutter_bloc
- Drift + sqlite3_flutter_libs
- flutter_map + flutter_map_marker_cluster
- GetIt
- connectivity_plus
- Workmanager

## Estrutura do projeto

Organizacao principal:

- lib/core: banco, DI, tema e erros base;
- lib/features/incidents: dominio, dados e apresentacao de ocorrencias;
- lib/features/map: cache de tiles, warmup, mapa e estado;
- lib/features/sync: orquestracao e servico de sincronizacao;
- tool: scripts utilitarios, incluindo geracao de massa de dados.

## Arquitetura

O projeto segue uma variacao de Clean Architecture, organizada por feature.

Cada feature separa responsabilidades em camadas:

- domain: entidades e casos de uso (regras de negocio, sem dependencia de UI, banco ou framework);
- data: implementacoes concretas de repositorios, datasources locais/remotos e mapeamentos;
- presentation: estado e interface (Cubit, estados e widgets/paginas).

Direcao de dependencias:

- a camada de presentation depende de use cases do domain;
- o domain depende de contratos (abstracoes), nunca de implementacoes concretas;
- a camada data implementa os contratos do domain e integra com Drift, rede e cache.

No projeto, essa separacao aparece principalmente em:

- incidents: fluxo de ocorrencias com repositorio, use cases e Cubit;
- map: renderizacao, cache de tiles e comportamento de mapa;
- sync: orquestracao de fila pendente e envio em foreground/background.

## Uso de Cubit

O gerenciamento de estado foi padronizado com flutter_bloc/Cubit para manter fluxos previsiveis e testaveis.

Padrao adotado:

- cada fluxo de tela exposto por um Cubit dedicado;
- estados imutaveis para representar carregamento, sucesso, erro e atualizacoes incrementais;
- regra de negocio fora da UI: Cubit coordena casos de uso, nao acessa banco diretamente.

Exemplo de fluxo no modulo de ocorrencias:

1. a tela solicita acao ao Cubit (carregar, seed, criar, sincronizar);
2. o Cubit executa use cases do dominio;
3. os use cases delegam para contratos de repositorio;
4. repositorios concretos (data) usam datasources locais/remotos;
5. o Cubit emite novo estado para a UI renderizar.

Beneficios praticos dessa abordagem:

- menor acoplamento entre UI e infraestrutura;
- maior facilidade para substituir gateway fake por backend real;
- testes unitarios mais simples em Cubits, use cases e repositorios;
- evolucao incremental por feature sem quebrar responsabilidades.

## Convencoes de Clean Architecture no projeto

- contratos no domain, implementacoes no data;
- injecao de dependencias centralizada em lib/core/di;
- sem logica de negocio em widgets;
- casos de uso com responsabilidade unica (ex.: contar, adicionar, sincronizar);
- adaptadores de infraestrutura isolados (Drift, cache de mapa, servicos de sync).

## Como executar

### 1) Pre-requisitos

- Flutter SDK instalado;
- dispositivo/emulador configurado para Android, iOS, web ou desktop.

### 2) Instalar dependencias

```bash
flutter pub get
```

### 3) Gerar arquivos do Drift

```bash
dart run build_runner build --delete-conflicting-outputs
```

### 4) Rodar o app

```bash
flutter run
```

No primeiro carregamento do mapa, se o banco local estiver vazio, o app aplica seed automatico a partir do asset:

- data/incidents_grande_sp_15000.json

## Massa de dados (15k+ ocorrencias)

Para gerar JSON com mais de 14k ocorrencias concentradas na Grande Sao Paulo:

```bash
dart run tool/generate_incidents_grande_sp.dart --count=15000
```

Padrao de saida:

- data/incidents_grande_sp_15000.json

Argumentos opcionais:

- --count=20000: quantidade de ocorrencias (deve ser > 14000);
- --seed=20260415: seed para reproducibilidade;
- --output=data/incidents_custom.json: caminho customizado de saida.

Formato gerado:

- metadados de geracao (generatedAt, region, seed, count);
- lista incidents com id, titulo, descricao, latitude, longitude, syncStatus, createdAt e updatedAt.

## Testes

Executar todos os testes:

```bash
flutter test
```

Atualmente, o foco de cobertura esta em:

- regras de expiracao de cache;
- persistencia/recuperacao de tiles;
- limites, cooldown e cancelamento no warmup de tiles.

## Fluxo de sincronizacao atual

1. nova ocorrencia local entra como pending;
2. item entra na fila local de sync;
3. sincronizacao tenta enviar para o gateway;
4. no estado atual, o gateway fake apenas simula latencia;
5. ocorrencias enviadas sao marcadas como synced no banco local.

## Limitacoes atuais

- nao ha integracao com API real de backend para ocorrencias;
- nao ha estrategia de paginacao/viewport com backend;
- seed local e voltado para ambiente de desenvolvimento e benchmark visual.
