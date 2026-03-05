#!/bin/bash
# Binance Portfolio Margin API Helper
# Usage: ./papi.sh <command> [options]

set -e

BASE_URL="${BINANCE_PAPI_URL:-https://papi.binance.com}"
API_KEY="${BINANCE_API_KEY}"
API_SECRET="${BINANCE_API_SECRET}"

# Check credentials
if [[ -z "$API_KEY" || -z "$API_SECRET" ]]; then
    echo "Error: BINANCE_API_KEY and BINANCE_API_SECRET must be set" >&2
    exit 1
fi

# Generate signature
sign() {
    echo -n "$1" | openssl dgst -sha256 -hmac "$API_SECRET" | cut -d' ' -f2
}

# Make signed request
request() {
    local method="$1"
    local endpoint="$2"
    local params="$3"
    
    local ts=$(date +%s000)
    local full_params="${params:+$params&}timestamp=$ts"
    local sig=$(sign "$full_params")
    
    curl -s -X "$method" -H "X-MBX-APIKEY: $API_KEY" \
        "${BASE_URL}${endpoint}?${full_params}&signature=${sig}"
}

# Commands
case "$1" in
    account)
        # Get account info
        request GET "/papi/v1/account" ""
        ;;
    
    balance)
        # Get balance, optionally for specific asset
        if [[ -n "$2" ]]; then
            request GET "/papi/v1/balance" "asset=$2"
        else
            request GET "/papi/v1/balance" ""
        fi
        ;;
    
    um-positions)
        # Get UM positions
        if [[ -n "$2" ]]; then
            request GET "/papi/v1/um/positionRisk" "symbol=$2"
        else
            request GET "/papi/v1/um/positionRisk" ""
        fi
        ;;
    
    cm-positions)
        # Get CM positions
        if [[ -n "$2" ]]; then
            request GET "/papi/v1/cm/positionRisk" "pair=$2"
        else
            request GET "/papi/v1/cm/positionRisk" ""
        fi
        ;;
    
    um-order)
        # Place UM order
        # Usage: ./papi.sh um-order BTCUSDT BUY MARKET 0.001
        # Or: ./papi.sh um-order BTCUSDT BUY LIMIT 0.001 50000
        local symbol="$2"
        local side="$3"
        local type="$4"
        local quantity="$5"
        local price="$6"
        
        if [[ -z "$symbol" || -z "$side" || -z "$type" || -z "$quantity" ]]; then
            echo "Usage: $0 um-order <symbol> <side> <type> <quantity> [price]" >&2
            exit 1
        fi
        
        local params="symbol=$symbol&side=$side&type=$type&quantity=$quantity"
        if [[ "$type" == "LIMIT" ]]; then
            if [[ -z "$price" ]]; then
                echo "Error: LIMIT order requires price" >&2
                exit 1
            fi
            params="${params}&price=$price&timeInForce=GTC"
        fi
        
        request POST "/papi/v1/um/order" "$params"
        ;;
    
    um-cancel)
        # Cancel UM order
        # Usage: ./papi.sh um-cancel BTCUSDT <orderId>
        local symbol="$2"
        local order_id="$3"
        
        if [[ -z "$symbol" || -z "$order_id" ]]; then
            echo "Usage: $0 um-cancel <symbol> <orderId>" >&2
            exit 1
        fi
        
        request DELETE "/papi/v1/um/order" "symbol=$symbol&orderId=$order_id"
        ;;
    
    um-cancel-all)
        # Cancel all UM orders for symbol
        # Usage: ./papi.sh um-cancel-all BTCUSDT
        local symbol="$2"
        
        if [[ -z "$symbol" ]]; then
            echo "Usage: $0 um-cancel-all <symbol>" >&2
            exit 1
        fi
        
        request DELETE "/papi/v1/um/allOpenOrders" "symbol=$symbol"
        ;;
    
    um-orders)
        # Get UM open orders
        if [[ -n "$2" ]]; then
            request GET "/papi/v1/um/openOrders" "symbol=$2"
        else
            request GET "/papi/v1/um/openOrders" ""
        fi
        ;;
    
    cm-order)
        # Place CM order (similar to um-order but for coin-margined)
        local symbol="$2"
        local side="$3"
        local type="$4"
        local quantity="$5"
        local price="$6"
        
        if [[ -z "$symbol" || -z "$side" || -z "$type" || -z "$quantity" ]]; then
            echo "Usage: $0 cm-order <symbol> <side> <type> <quantity> [price]" >&2
            exit 1
        fi
        
        local params="symbol=$symbol&side=$side&type=$type&quantity=$quantity"
        if [[ "$type" == "LIMIT" ]]; then
            if [[ -z "$price" ]]; then
                echo "Error: LIMIT order requires price" >&2
                exit 1
            fi
            params="${params}&price=$price&timeInForce=GTC"
        fi
        
        request POST "/papi/v1/cm/order" "$params"
        ;;
    
    time)
        # Get server time (no auth needed)
        curl -s "${BASE_URL}/papi/v1/ping"
        echo ""
        date +%s000
        ;;
    
    *)
        echo "Binance Portfolio Margin API Helper"
        echo ""
        echo "Usage: $0 <command> [options]"
        echo ""
        echo "Commands:"
        echo "  account              Get account info (uniMMR, equity, status)"
        echo "  balance [asset]      Get balance (all or specific asset)"
        echo "  um-positions [sym]   Get UM positions"
        echo "  cm-positions [pair]  Get CM positions"
        echo "  um-orders [symbol]   Get UM open orders"
        echo "  um-order <sym> <side> <type> <qty> [price]   Place UM order"
        echo "  um-cancel <sym> <orderId>                    Cancel UM order"
        echo "  um-cancel-all <sym>                          Cancel all UM orders"
        echo "  cm-order <sym> <side> <type> <qty> [price]   Place CM order"
        echo "  time                 Check server time vs local"
        echo ""
        echo "Environment:"
        echo "  BINANCE_API_KEY      API Key (required)"
        echo "  BINANCE_API_SECRET   API Secret (required)"
        echo "  BINANCE_PAPI_URL     Base URL (default: https://papi.binance.com)"
        echo ""
        echo "Examples:"
        echo "  $0 account"
        echo "  $0 balance USDT"
        echo "  $0 um-positions BTCUSDT"
        echo "  $0 um-order BTCUSDT BUY MARKET 0.001"
        echo "  $0 um-order BTCUSDT BUY LIMIT 0.001 50000"
        echo "  $0 um-cancel BTCUSDT 12345678"
        ;;
esac
