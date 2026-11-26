# nucleo-f446re-tools

Ferramentas para usar o ST-LINK embutido da placa **NUCLEO-F446RE** como gravador/depurador de outros STM32 pelo conector **CN4 (SWD)**.

## Reset_NUCLEO_F446RE.bat

Deixa o STM32F446RE da própria NUCLEO "inerte" para que ele não interfira na gravação de um alvo externo.

### Por que é necessário

Para gravar um alvo externo pelo CN4, o MCU da placa precisa ficar parado. O ST-LINK não consegue manter o NRST em nível baixo depois que o `STM32_Programmer_CLI` desconecta. Por isso o script faz um **mass erase** do F446RE:

- com a flash apagada, o vetor de reset vale `0xFFFFFFFF` e o MCU entra em *lockup* logo após o reset;
- todos os GPIOs ficam no estado de reset (entrada / alta impedância) e não interferem nas linhas SWD nem no NRST;
- esse estado continua mesmo depois de desligar e religar a placa.

> **Atenção:** o script apaga **toda** a flash do STM32F446RE da NUCLEO. Antes de apagar, ele confere se o Device ID é `0x421` (STM32F446xx) e pede confirmação.

### Requisitos

- Windows
- `STM32_Programmer_CLI.exe` (vem com o STM32CubeProgrammer ou com o STM32CubeIDE)

O caminho padrão no script aponta para o programador que vem no STM32CubeIDE 1.13.1:

```
C:\ST\STM32CubeIDE_1.13.1\STM32CubeIDE\plugins\com.st.stm32cube.ide.mcu.externaltools.cubeprogrammer.win32_2.1.0.202305091550\tools\bin\STM32_Programmer_CLI.exe
```

Se a sua instalação estiver em outro lugar, passe o caminho como parâmetro (veja [Uso](#uso)) ou edite a variável `PROGRAMMER` no início do script.

### Procedimento

1. **Coloque os jumpers CN2** para ligar o ST-LINK ao F446RE da placa.
2. Ligue a NUCLEO no USB e **execute o script**:
   ```bat
   Reset_NUCLEO_F446RE.bat
   ```
   Confirme com `S` quando o script pedir.
3. Quando aparecer "Concluído", **retire os jumpers CN2**.
4. **Ligue o alvo externo no CN4 (SWD):**

   | Pino CN4 | Sinal       | Observação                                  |
   |:--------:|-------------|---------------------------------------------|
   | 1        | VDD_TARGET  | Tensão do alvo (referência, não alimenta)   |
   | 2        | SWCLK       |                                             |
   | 3        | GND         |                                             |
   | 4        | SWDIO       |                                             |
   | 5        | NRST        |                                             |
   | 6        | SWO         | Opcional (trace)                            |

5. Grave/depure o alvo externo normalmente pelo STM32CubeIDE ou pelo STM32CubeProgrammer.

Para voltar a usar o F446RE da placa, recoloque os jumpers CN2 e grave um firmware nele.

### Uso

```
Reset_NUCLEO_F446RE.bat [caminho para STM32_Programmer_CLI.exe] [/y] [/help]
```

| Opção     | Descrição                                   |
|-----------|---------------------------------------------|
| *caminho* | Caminho do `STM32_Programmer_CLI.exe`        |
| `/y`      | Não pede confirmação antes de apagar        |
| `/help`   | Mostra a ajuda e sai                        |

Exemplo:

```bat
Reset_NUCLEO_F446RE.bat "C:\Program Files\STMicroelectronics\STM32Cube\STM32CubeProgrammer\bin\STM32_Programmer_CLI.exe" /y
```

### Erros comuns

- **`STM32_Programmer_CLI.exe nao encontrado`**: o caminho do programador está errado. Passe o caminho correto como parâmetro.
- **`Falha ao conectar no alvo via SWD`**: confira o cabo USB e os jumpers CN2, e feche outros programas que estejam usando o ST-LINK (por exemplo, uma sessão de debug aberta).
- **`Alvo incorreto`**: o ST-LINK encontrou um MCU que não é o STM32F446. Provavelmente um alvo externo continua ligado no CN4. Desligue esse alvo e recoloque os jumpers CN2.
