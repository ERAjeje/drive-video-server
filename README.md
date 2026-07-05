# Servidor Google Drive -> WebDAV com mTLS por dispositivo

Este projeto monta uma stack minima para expor pastas selecionadas do Google Drive via `WebDAV` sobre `HTTPS`, com autenticacao forte por dispositivo usando `mTLS`.

## Escolha de arquitetura

Foi escolhida a abordagem de `mTLS por dispositivo`, em vez de `URL assinada`, pelos motivos abaixo:

- Funciona melhor com `WebDAV`, incluindo listagem de diretorios e streaming com `Range requests`.
- Nao exige um servico adicional para assinar e validar URLs.
- Evita vazamento de acesso em links copiados, logs e historico do player.
- Permite revogar um aparelho removendo o certificado confiado pelo servidor.

Nesta implementacao, cada aparelho recebe um certificado proprio e autoassinado. O proxy confia apenas nos certificados explicitamente cadastrados em `pki/clients/allowed`. Isso simplifica a revogacao: remova o certificado do aparelho e recarregue o `Caddy`.

## Componentes

- `Caddy`: termina `TLS`, exige certificado cliente e faz proxy para o `rclone`.
- `rclone serve webdav`: expoe a pasta do Google Drive em modo somente leitura.
- `scripts/issue-device-cert.sh`: emite um certificado por dispositivo e gera um bundle `PKCS#12`.
- `scripts/revoke-device-cert.sh`: remove o certificado confiado de um dispositivo.

## Estrutura

- `docker-compose.yml`: stack principal.
- `Caddyfile`: proxy reverso com `mTLS`.
- `config/rclone/rclone.conf.example`: modelo do remote `rclone`.
- `config/rclone/include.txt.example`: permite limitar as pastas expostas.
- `pki/generated/devices`: saida dos certificados emitidos.
- `pki/clients/allowed`: certificados publicos autorizados no servidor.

## Pre-requisitos

- DNS do seu dominio apontando para o servidor, por exemplo `media.exemplo.com`.
- Portas `80/tcp` e `443/tcp` abertas para o host.
- `Docker` e `Docker Compose` instalados.
- `openssl` disponivel no host.
- `rclone` configurado fora do container para gerar `config/rclone/rclone.conf`.

## 1. Bootstrap inicial

```bash
make bootstrap
```

Isso cria diretorios locais, copia os exemplos para arquivos editaveis e inicializa o bundle de certificados confiados.

## 2. Ajuste o arquivo `.env`

Edite `.env`:

```dotenv
DOMAIN=media.exemplo.com
ACME_EMAIL=voce@exemplo.com
RCLONE_REMOTE_NAME=gdrive
RCLONE_REMOTE_PATH=/Videos
```

## 3. Configure o `rclone`

Use uma conta Google dedicada e com acesso apenas ao conteudo que sera exposto.

Exemplo recomendado:

1. Instale `rclone` no host.
2. Execute `rclone config`.
3. Crie um remote chamado `gdrive`.
4. Use escopo `drive.readonly`.
5. Copie o arquivo gerado para `config/rclone/rclone.conf`.

O arquivo `config/rclone/include.txt` limita quais diretorios aparecem no servidor. Exemplo:

```txt
+ Filmes/**
+ Series/**
- *
```

## 4. Emitir um certificado para um dispositivo

Exemplo para um aparelho chamado `vlc-sala`:

```bash
make issue-device DEVICE=vlc-sala PASSWORD='senha-forte-do-p12'
```

Saidas geradas:

- `pki/generated/devices/vlc-sala/client.crt`
- `pki/generated/devices/vlc-sala/client.key`
- `pki/generated/devices/vlc-sala/client.p12`

O arquivo `client.p12` e o que normalmente voce importa no sistema do aparelho ou no armazenamento de certificados usado pelo player.

## 5. Subir a stack

```bash
make up
```

Na primeira subida, o `Caddy` tenta emitir automaticamente o certificado publico do dominio usando `Let's Encrypt`.

## 6. Conectar pelo VLC

Depois de importar o certificado do dispositivo, use uma URL como:

```text
dav://media.exemplo.com/
```

Dependendo da plataforma, o `VLC` pode reutilizar o armazenamento de certificados do sistema operacional. Em aparelhos onde o `VLC` nao apresenta o certificado cliente corretamente, a alternativa pratica costuma ser importar o certificado no sistema e testar primeiro com um cliente `WebDAV` ou navegador compatível.

## Revogacao de um dispositivo

Para revogar `vlc-sala`:

```bash
make revoke-device DEVICE=vlc-sala
make reload-caddy
```

Isso remove o certificado confiado do servidor. Mesmo que o aparelho ainda possua o `client.p12`, ele nao conseguira mais autenticar.

## Operacao recomendada

- Mantenha `rclone` em modo somente leitura.
- Use uma conta Google dedicada ao servico.
- Compartilhe para essa conta apenas as pastas necessarias.
- Nao exponha a porta do `rclone`; somente `80/443` do `Caddy`.
- Proteja backup de `client.p12` e da chave privada de cada dispositivo.
- Se um aparelho for perdido, revogue o certificado e gere outro.

## Limites e proximos passos

- Esta stack nao implementa painel administrativo.
- A revogacao e feita por lista de certificados confiados no proxy.
- Para auditoria mais forte, o proximo passo natural e adicionar logs por identidade do certificado cliente e exportacao para um coletor central.
- Se voce quiser isolar ainda mais por dispositivo, podemos no passo seguinte adicionar regras por certificado para restringir pastas diferentes por aparelho.
