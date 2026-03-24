# 🚀 LimpezaPC.ps1 - Automação de Manutenção Windows

Este é um script robusto em **PowerShell** desenvolvido para automatizar a manutenção preventiva e a limpeza de ficheiros temporários em sistemas Windows. É uma ferramenta útil para administradores de sistemas e utilizadores que desejam otimizar o desempenho do PC sem a necessidade de softwares de terceiros.

##  Funcionalidades Principais

O script realiza uma varredura profunda e segura nas seguintes áreas:

* **Temporários do Utilizador & Sistema:** Limpeza completa das pastas `%TEMP%` e `C:\Windows\Temp`.
* **Cache de Navegadores:** Remove ficheiros temporários do **Google Chrome**, **Microsoft Edge** e **Firefox** (preservando o histórico de navegação).
* **Windows Update:** Interrompe temporariamente o serviço de atualização para limpar a cache de downloads corrompidos ou antigos.
* **Prefetch & Logs:** Remove ficheiros de pré-carregamento com mais de 30 dias e logs de erro do sistema.
* **Lixeira:** Esvazia a lixeira de todos os utilizadores.
* **Disk Cleanup Nativo:** Opção para executar a ferramenta de limpeza de disco do Windows (`cleanmgr.exe`) com configurações otimizadas.
* **Relatório Final:** Exibe o total de espaço libertado e gera um ficheiro de log no Ambiente de Trabalho.

##  Como Executar

> [!IMPORTANT]
> Para que o script consiga aceder a pastas do sistema (como a do Windows Update), ele deve ser executado com **privilégios de Administrador**.

1.  Faça o download do ficheiro `LimpezaPC.ps1`.
2.  Clique com o botão direito no ícone do PowerShell e selecione **"Executar como Administrador"**.
3.  Navegue até à pasta onde guardou o ficheiro e execute:
    ```powershell
    .\LimpezaPC.ps1
    ```

*Nota: Se receber um erro de permissão de execução, use o comando abaixo e tente novamente:*
`Set-ExecutionPolicy RemoteSigned -Scope CurrentUser`

##  Tecnologias e Requisitos

* **Linguagem:** PowerShell 5.0 ou superior.
* **Sistema Operativo:** Windows 10 ou Windows 11.
* **Módulos:** Utiliza comandos nativos e objetos COM para interação com a Shell do Windows.

##  Autor

**Rafael Vicente**

* **Stack:** JavaScript, TypeScript, Node.js e Linux
* **Objetivo:** Especialista em Desenvolvimento Web e Ethical Hacking

---
*Este projeto faz parte do meu portfólio de automação e administração de sistemas.*