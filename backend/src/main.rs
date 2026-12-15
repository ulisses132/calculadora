use std::io;
use tower_http::cors::CorsLayer;
use axum::{
    extract::Query,
    http::StatusCode,
    routing::get,
    Json,
    Router,
};
use serde::{Deserialize, Serialize};


#[derive(Deserialize)]
struct PedidoCalculo {
    a: f64,
    b: f64,
    operacao: String,
}

#[derive(Serialize)]
struct RespostaCalculo {
    resultado: f64,
}

#[derive(Serialize)]
struct RespostaErro {
    erro: String,
}

fn somar(a: f64, b: f64) -> f64 {
    a + b
}

fn multiplicar(a: f64, b: f64) -> f64 {
    a * b
}

fn dividir(a: f64, b: f64) -> Result<f64, &'static str> { //devolve um número f64 em caso de sucesso ou uma mensagem de texto em caso de erro.
    if b == 0.0 {
        Err("Não é possível dividir por zero.")
    } else {
        Ok(a / b)
    }
}

fn ler_numero() -> f64 {
    loop {
        let mut entrada = String::new();
        io::stdin()
            .read_line(&mut entrada)
            .expect("Não foi possível ler o número.");

        match entrada.trim().parse::<f64>() {
            Ok(numero) => return numero,
            Err(_) => println!("Escreve um número válido."),
        }
    }
}

fn calcular(a: f64, b: f64, operacao: &str) -> Result<f64, &'static str> {
    match operacao {
        "+" => Ok(somar(a, b)),
        "-" => Ok(somar(a, -b)),
        "*" => Ok(multiplicar(a, b)),
        "/" => dividir(a, b),
        _ => Err("Operação inválida."),
    }
}
fn calculadora_terminal() {
    println!("Escreve o primeiro número:");
    let a = ler_numero();

    println!("Escreve o segundo número:");
    let b = ler_numero();

    let mut entrada = String::new();

    println!("Escolhe a operação (+, -, *, /):");
    io::stdin()
        .read_line(&mut entrada)
        .expect("Não foi possível ler a operação.");

    let operacao = entrada.trim();

    match calcular(a, b, operacao) {    
        Ok(resultado) => println!("O resultado é: {}", resultado),
        Err(mensagem) => println!("Erro: {}", mensagem),
        }
}

async fn testar_calculo(
    Query(pedido): Query<PedidoCalculo>,
) -> Result<Json<RespostaCalculo>, (StatusCode, Json<RespostaErro>)> {
    match calcular(pedido.a, pedido.b, &pedido.operacao) {
        Ok(resultado) => Ok(Json(RespostaCalculo {
            resultado,
        })),
        Err(mensagem) => Err((
            StatusCode::BAD_REQUEST,
            Json(RespostaErro {
                erro: mensagem.to_string(),
            }),
        )),
    }
}

#[tokio::main]
async fn main() {

    let app = Router::new()
    .route("/", get(|| async { "Calculadora pronta!" }))
    .route("/calcular", get(testar_calculo))
    .layer(CorsLayer::permissive());
    
    let listener = tokio::net::TcpListener::bind("127.0.0.1:8080")
        .await
        .expect("Não foi possível abrir a porta 8080.");
    
    println!("Servidor em http://127.0.0.1:8080");

    axum::serve(listener, app)
        .await
        .expect("Erro ao executar o servidor.");
}