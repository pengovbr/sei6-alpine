# sei6-alpine para DEV

![Resultados do build](https://github.com/pengovbr/sei6-alpine/actions/workflows/publish.yml/badge.svg)

Imagem docker para SEI 6 no php85 no Alpine 3.24 - Versão DEV

Essa imagem serve somente para MySQL, MariaDB e Postgres.

Banco sqlserver não tem suporte.

Para banco Oracle usar imagem [sei5-alpine-oracle](https://hub.docker.com/r/processoeletronico/sei6-alpine-oracle).

> **⚠️ ATENÇÃO**
>
> Para banco de dados **SQL Server**, utilize a imagem [sei6-alpine-sqlserver](https://hub.docker.com/r/processoeletronico/sei6-alpine-sqlserver).
>
> Essa imagem **não possui suporte a `ISO-8859-1`** e, por isso, **não funciona corretamente em ambientes que utilizam essa codificação**.
