#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if command -v swipl >/dev/null 2>&1; then
    SWIPL="swipl"
else
    echo "[ERRO] SWI-Prolog (swipl) nao encontrado no PATH." >&2
    echo "No Ubuntu/Debian, instale com: sudo apt install swi-prolog" >&2
    exit 1
fi

menu_interativo() {
    while true; do
        cat <<'EOF'

============================================================
  Matchmaking Competitivo - Implementacao Logica [P4-ETAPA-07]
============================================================
  1. Rodar relatorio completo (-relatorio ../testes)
  2. Rodar suite de testes automatizados (28 verificacoes)
  3. Rodar as 12 consultas da base de conhecimento
  4. Executar um cenario especifico (n01..n10, l01..l05, i01..i04)
  5. Abrir REPL interativo do Prolog (consultas ao vivo)
  0. Sair

EOF
        read -r -p "Escolha uma opcao: " op || break
        case "$op" in
            1)
                echo ""
                "$SWIPL" -q -s "$SCRIPT_DIR/main.pl" -g main_cli -- -relatorio "$SCRIPT_DIR/../testes" || true
                ;;
            2)
                echo ""
                "$SWIPL" -q -s "$SCRIPT_DIR/testes.pl" -g "executar_testes, halt." || true
                ;;
            3)
                echo ""
                "$SWIPL" -q -s "$SCRIPT_DIR/consultas.pl" -g "executar_consultas, halt." || true
                ;;
            4)
                read -r -p "Digite o cenario (ex: n01, n03, l02, i04): " cen || continue
                if [[ -z "$cen" ]]; then
                    echo "Nenhum cenario informado."
                    continue
                fi
                echo ""
                "$SWIPL" -q -s "$SCRIPT_DIR/main.pl" -g "executar_cenario($cen), halt." || true
                ;;
            5)
                "$SWIPL" -q -s "$SCRIPT_DIR/main.pl" -g "ajuda_repl" || true
                ;;
            0)
                exit 0
                ;;
            *)
                echo "Opcao invalida."
                ;;
        esac
    done
}

if [[ $# -eq 0 ]]; then
    menu_interativo
    exit 0
fi

case "$1" in
    testes)
        exec "$SWIPL" -q -s "$SCRIPT_DIR/testes.pl" -g "executar_testes, halt."
        ;;
    consultas)
        exec "$SWIPL" -q -s "$SCRIPT_DIR/consultas.pl" -g "executar_consultas, halt."
        ;;
    cenario)
        if [[ $# -lt 2 ]]; then
            echo "Uso: $(basename "$0") cenario <id>   (ex: n01, n03, l02, i04)" >&2
            exit 2
        fi
        exec "$SWIPL" -q -s "$SCRIPT_DIR/main.pl" -g "executar_cenario($2), halt."
        ;;
    repl)
        exec "$SWIPL" -q -s "$SCRIPT_DIR/main.pl" -g "ajuda_repl"
        ;;
    *)
        exec "$SWIPL" -q -s "$SCRIPT_DIR/main.pl" -g main_cli -- "$@"
        ;;
esac
