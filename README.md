# Atelier â€” Sistema de GestÃ£o de Loja de Roupas

Projeto de manutenÃ§Ã£o â€” **nÃ­vel avanÃ§ado**. CatÃ¡logo com variaÃ§Ãµes de tamanho/cor, clientes,
cupons de desconto e pedidos com mÃºltiplos itens.

Este Ã© o projeto mais complexo da sequÃªncia: 7 entidades relacionadas (Categoria, Produto,
VariaÃ§Ã£o, Cliente, Cupom, Pedido, Item do Pedido), regras de negÃ³cio de e-commerce de verdade
(estoque por variaÃ§Ã£o, cÃ¡lculo de desconto, total do pedido) e frontend em **React + TypeScript**.

## Tecnologias
- Backend: Java + Spring Boot (porta 8085)
- Banco de dados: PostgreSQL (via Docker, porta 5437)
- Frontend: React + TypeScript + Vite (porta 5177)

Requisito local do backend: Java 17 ou superior. O projeto usa Spring Boot 3, entao nao funciona
com Java 11.

## Como rodar

1. **Subir o banco de dados** (dentro desta pasta)
   ```
   docker compose up -d
   ```

2. **Rodar o backend**
   ```
   .\backend\run-backend.ps1
   ```
   Se vocÃª jÃ¡ estiver dentro da pasta `backend`, use apenas `.\run-backend.ps1`.
   O script tenta abrir o Docker Desktop e subir o `db-loja` automaticamente se o banco ainda
   nÃ£o estiver no ar.
   Se preferir rodar o `mvn` diretamente, ajuste o `JAVA_HOME` para um JDK 17+ antes e inicie o
   Docker/`db-loja` manualmente.
   As tabelas sÃ£o criadas automaticamente e populadas com dados de exemplo â€” categorias, produtos
   com variaÃ§Ãµes, clientes e trÃªs cupons (repare bem nas datas de validade e no status de cada um).

3. **Rodar o frontend** (em outro terminal)
   ```
   cd frontend
   npm install
   npm run dev
   ```

4. Acesse **http://localhost:5177** no navegador.

## O que fazer

Use o sistema pelas 5 Ã¡reas do menu lateral (Pedidos, Produtos, Categorias, Clientes, Cupons):

- Cadastre produtos novos e suas variaÃ§Ãµes de tamanho/cor
- Filtre o catÃ¡logo por categoria
- Monte um pedido: escolha cliente, adicione itens (repare no subtotal estimado no carrinho antes
  de finalizar) e tente aplicar os cupons cadastrados
- Adicione o mesmo item duas vezes ao carrinho e veja o que acontece
- Depois de finalizar um pedido, confira se o total cobrado bate com o que era esperado
- Tente excluir uma categoria que jÃ¡ tem produtos cadastrados
- Lance uma nota... digo, um pedido com uma variaÃ§Ã£o que jÃ¡ tem pouco estoque, e veja se o estoque
  realmente diminui depois

Qualquer resultado que nÃ£o faÃ§a sentido Ã© candidato a chamado. Registre no Painel de ManutenÃ§Ã£o,
resolva, versione no Git seguindo o guia "Do chamado ao Pull Request", e mova o card para
"Incremento Entregue".

**Dica:** neste projeto o frontend Ã© TypeScript â€” preste atenÃ§Ã£o em bugs de tipo (um valor que
deveria ser nÃºmero chegando como texto, por exemplo). O compilador ajuda, mas nÃ£o pega tudo.
