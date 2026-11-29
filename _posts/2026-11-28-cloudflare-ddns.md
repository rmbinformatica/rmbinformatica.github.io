---
layout: post
title: "Cloudflare DDNS: atualize automaticamente seus registros DNS com Python"
date: 2026-11-28 00:00:00 -0300
categories: blog
autor: renato
lang: pt-BR
description: "Conheça o Cloudflare DDNS, ferramenta gratuita e de código aberto da RMB Informática para atualizar registros IPv4 e IPv6 na Cloudflare, com suporte a múltiplos domínios e contas."
---

Quem trabalha com infraestrutura de TI provavelmente já se deparou com a seguinte situação: você precisa acessar remotamente um servidor ou estabelecer uma conexão VPN com uma empresa, mas o endereço IP da conexão à internet daquela empresa não é fixo.

Enquanto o endereço IP não mudar, tudo funciona normalmente. O problema é que, dependendo do provedor de internet, basta reiniciar o equipamento de conexão para que a empresa receba um endereço IP diferente. E como saber qual é o novo endereço IP se você não está fisicamente na empresa?

Uma das formas de resolver esse problema é através do DNS dinâmico (DDNS, do inglês Dynamic DNS).

![Arte do Cloudflare DDNS da RMB Informática](/assets/images/blog/cloudflare-ddns-arte-catalogo.png)

## O que é DNS dinâmico?

Em vez de configurar o acesso ao servidor utilizando seu endereço IP, podemos utilizar um nome de domínio, por exemplo, `vpn.example.com`. Esse nome possui um registro DNS que aponta para o endereço IP público da conexão à internet.

A ideia do DNS dinâmico é bastante simples: sempre que o endereço IP mudar, alguma ferramenta deverá identificar essa mudança e atualizar o registro DNS correspondente. Dessa forma, não será necessário alterar o endereço do servidor nas configurações dos dispositivos que precisam acessá-lo. Basta continuar utilizando o mesmo nome de domínio, respeitando o tempo de atualização do cache DNS.

Existem diversos serviços de DDNS disponíveis na internet. Mas se você já utiliza a Cloudflare para gerenciar o DNS do seu domínio, por que não utilizar o seu próprio domínio para essa finalidade?

A Cloudflare disponibiliza uma API (interface de programação de aplicações) que permite, dentre outras coisas, consultar, criar e alterar registros DNS de maneira programática.

## Conheça o Cloudflare DDNS

Há algum tempo desenvolvi um pequeno script em Python para realizar exatamente essa tarefa: descobrir o endereço IP público da conexão à internet e atualizar um ou mais registros DNS na Cloudflare.

O script fazia parte do meu repositório pessoal de scripts Python no GitHub. Resolvi agora transformá-lo em um projeto independente, mantido pela RMB Informática, e aproveitar a oportunidade para implementar algumas melhorias e elaborar uma documentação que permita a outros profissionais de TI utilizarem a ferramenta em seus próprios ambientes.

Uma das características que procurei preservar desde o início foi a simplicidade. Para realizar uma tarefa que consiste basicamente em consultar um endereço IP e atualizar um registro DNS, não vejo necessidade de manter um serviço permanentemente em execução. Também não vejo necessidade de instalar o Docker especificamente para executar esse script.

Temos um script Python, um arquivo de configuração no formato INI e uma única dependência externa, a biblioteca requests. Podemos executá-lo no Linux, Windows ou macOS e utilizar os recursos de agendamento do próprio sistema operacional para automatizar a tarefa.

## Quais são os recursos da ferramenta?

Dentre os recursos implementados na versão 1.2.0, podemos destacar:

- Suporte tanto ao IPv4 quanto ao IPv6, através dos registros DNS do tipo A e AAAA, respectivamente.
- Possibilidade de atualizar diversos registros DNS, inclusive de domínios e contas Cloudflare diferentes, utilizando um único arquivo de configuração.
- Autenticação através de tokens de API com permissões restritas às zonas DNS que desejamos administrar, mantendo a compatibilidade com o método de autenticação utilizado na versão original do script.
- Possibilidade de armazenar o token diretamente no arquivo de configuração ou de utilizar variáveis de ambiente.
- Verificação do endereço IP cadastrado na Cloudflare antes de realizar a atualização. Se o endereço IP não mudou, não há necessidade de alterar o registro.
- Atualização apenas do endereço IP, preservando as demais propriedades do registro DNS, como o TTL e a configuração do proxy da Cloudflare.
- Busca automática do registro DNS pelo nome e tipo, sem a necessidade de informar o identificador do registro (Record ID), desde que exista apenas um registro correspondente.
- Possibilidade de criar automaticamente registros DNS que ainda não existem, através de um parâmetro específico.
- Modo de simulação, logs de execução, tratamento de erros e códigos de saída para integração com ferramentas de monitoramento.

Também foram implementados serviços alternativos para a descoberta do endereço IP público e testes automatizados para verificar o comportamento da ferramenta em diferentes situações.

## Um exemplo de utilização

Vamos supor que você deseja manter o registro IPv4 de `vpn.example.com` atualizado.

Após baixar a ferramenta e instalar suas dependências, basta criar um arquivo `config.ini` a partir do arquivo de exemplo disponibilizado no repositório.

~~~ini
[vpn_ipv4]
zone_id = SEU_ZONE_ID
host_record = vpn.example.com
api_token = SEU_API_TOKEN
~~~

O Zone ID identifica a zona DNS do domínio na Cloudflare e o API Token é a credencial que autoriza o script a consultar e modificar seus registros. Substitua os valores ilustrativos pelos seus dados reais e não compartilhe o arquivo que contém suas credenciais.

Não sabe como obter essas informações? Na documentação do projeto há instruções passo a passo para localizar o Zone ID e criar um token com as permissões necessárias. Também é possível informar o Record ID explicitamente quando houver mais de um registro do mesmo tipo com o mesmo nome.

Para verificar o que o script faria sem modificar nenhum registro DNS, execute:

~~~bash
python cloudflare_ddns.py --dry-run
~~~

Estando tudo correto, para realizar a atualização basta executar:

~~~bash
python cloudflare_ddns.py
~~~

E caso você queira que o script crie o registro se ele ainda não existir, pode utilizar o parâmetro:

~~~bash
python cloudflare_ddns.py --create-record
~~~

Os registros criados dessa forma utilizam TTL automático e são configurados inicialmente com o proxy desativado (DNS only).

## Como automatizar a atualização dos registros DNS?

No Linux podemos utilizar o cron para executar o script periodicamente. Uma configuração para executá-lo a cada cinco minutos, por exemplo, seria:

~~~cron
*/5 * * * * /opt/cloudflare-ddns/.venv/bin/python /opt/cloudflare-ddns/cloudflare_ddns.py --config /opt/cloudflare-ddns/config.ini
~~~

Naturalmente, você deverá adequar os caminhos à sua instalação. Se tiver dúvidas em relação à sintaxe utilizada pelo cron, aproveito para recomendar outra ferramenta que desenvolvi e que disponibilizamos gratuitamente: o [Gerador Online de Crontab](https://rmbinformatica.com.br/crontab/).

No Windows podemos utilizar o próprio Agendador de Tarefas. Já no macOS, podemos utilizar o cron ou o launchd.

É importante destacar que o DDNS resolve o problema da mudança do endereço IP, não o da ausência de um endereço público acessível. Se a conexão estiver atrás de CGNAT, por exemplo, atualizar um registro IPv4 não significa que será possível receber conexões vindas da internet. Também é necessário configurar adequadamente os serviços, o firewall e, quando pertinente, o redirecionamento de portas.

## Onde baixar a ferramenta?

O Cloudflare DDNS é um software gratuito e de código aberto, disponibilizado sob a licença MIT. Você pode utilizar o script em seus projetos pessoais, na sua empresa ou mesmo nos ambientes que administra para seus clientes.

A documentação está disponível em português, inglês, italiano, francês, alemão e espanhol, com instruções de instalação, exemplos de configuração, parâmetros de linha de comando e agendamento de tarefas.

- [Repositório do Cloudflare DDNS no GitHub](https://github.com/rmbinformatica/cloudflare-ddns)
- [Documentação em português](https://github.com/rmbinformatica/cloudflare-ddns/blob/main/README.md)

Se você é profissional de TI e acha que a ferramenta pode ser útil no seu dia a dia, fique à vontade para utilizá-la. Sugestões, correções e contribuições através do próprio GitHub são bem-vindas.

E se você precisa de auxílio para implementar soluções de acesso remoto, VPN ou gerenciamento de DNS na sua empresa, [entre em contato conosco](/contato.html) para conversarmos sobre as necessidades do seu ambiente.
