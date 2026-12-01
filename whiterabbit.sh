#!/bin/bash

VERDE='\e[1;92m'
CIAN='\e[1;96m'
RESET='\e[0m'
FECHA=$(date +"%d/%m/%Y %H:%M:%S")

echo -e "${VERDE}"
echo "|_|         |_| |_|   |_| |_| |_|_|_|_|_| |_|_|_|_|    |_|_|_|       |_|     |_|_|    |_|_|    |_| |_|_|_|_|_|"
echo "|_|         |_| |_|_ _|_| |_|     |_|     |_|_ _       |_|   |_|    |_|_|    |_| |_|  |_| |_|  |_|     |_|    "
echo "|_|   |_|   |_| |_|_|_|_| |_|     |_|     |_|_|_|      |_|   |_|   |_| |_|   |_|_|    |_|_|    |_|     |_|    "
echo "|_| _|_|_|_ |_| |_|   |_| |_|     |_|     |_|          |_|_|_|    |_|___|_|  |_|  |_| |_|  |_| |_|     |_|    "
echo "|_|_|     |_|_| |_|   |_| |_|     |_|     |_|_|_|_|    |_|   |_| |_|     |_| |_|_|_|  |_|_|_|  |_|     |_|    "
echo -e "${RESET}"

read -p "[?] Elige dominio a investigar: " DOMINIO

echo -e "\n${CIAN}[~] Extrayendo registros DNS e IPs...${RESET}"
RESULTADOS_DNS=$(dig +short A MX TXT "$DOMINIO")

echo -e "${CIAN}[~] Buscando subdominios en certificados SSL (crt.sh)...${RESET}"
RESULTADOS_SUBS=$(curl -s "https://crt.sh{DOMINIO}&output=json" | jq -r '.[].name_value' 2>/dev/null | sed 's/\*\.//g' | sort -u)

echo -e "${CIAN}[~] Buscando documentos PDF publicos...${RESET}"
RESULTADOS_DOCS=$(curl -s -A "Mozilla/5.0" "https://duckduckgo.com{DOMINIO}+filetype%3Apdf" | grep -oE 'https?://[^"]+\.pdf' | sort -u)

echo -e "${CIAN}[~] Abriendo Google Dorks en el navegador...${RESET}"
DORKS=(
    "site:${DOMINIO} filetype:pdf"
    "site:${DOMINIO} filetype:docx OR filetype:xlsx"
    "site:${DOMINIO} inurl:admin OR inurl:login"
    "site:${DOMINIO} ext:sql OR ext:bak OR ext:log"
)

for dork in "${DORKS[@]}"; do
    QUERY=$(echo "$dork" | sed 's/ /+/g')
    xdg-open "https://google.com{QUERY}" 2>/dev/null &
    sleep 1
done

echo -e "\n${VERDE}[*] Investigacion finalizada.${RESET}"
read -p "[?] Generar informe? [s/n]: " SINO

if [[ "$SINO" == "s" || "$SINO" == "S" ]]; then
    echo "[+] Generando informe con los resultados..."
    FECHA_ARCHIVO=$(date +"%Y-%m-%d_%H-%M")
    ARCHIVO="informe_${DOMINIO}_${FECHA_ARCHIVO}.inf"

    {
        echo "=================================================="
        echo " INFORME DE AUDITORIA OSINT - WHITE RABBIT"
        echo "=================================================="
        echo "Objetivo : $DOMINIO"
        echo "Fecha    : $FECHA"
        echo ""
        echo "--- [1] REGISTROS DNS (A, MX, TXT) ---"
        echo "${RESULTADOS_DNS:-Sin resultados}"
        echo ""
        echo "--- [2] SUBDOMINIOS ENCONTRADOS (crt.sh) ---"
        echo "${RESULTADOS_SUBS:-Sin resultados}"
        echo ""
        echo "--- [3] DOCUMENTOS PDF DETECTADOS ---"
        echo "${RESULTADOS_DOCS:-Sin resultados}"
        echo ""
        echo "--- [4] DORKS LANZADOS EN NAVEGADOR ---"
        printf " - %s\n" "${DORKS[@]}"
    } > "$ARCHIVO"

    echo -e "${VERDE}[*] Informe completo guardado en: $ARCHIVO${RESET}"
else
    echo "[-] Saliendo sin generar informe."
fi
