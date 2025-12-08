import 'package:flutter/material.dart';
import 'package:aplicacao/services/database.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController emailController = TextEditingController();
  bool _isLoading = false;

  Future<void> _verificarEmailNoBanco() async {
    final emailDigitado = emailController.text.trim();

    // 1. Validações
    if (emailDigitado.isEmpty) {
      _mostrarSnack('Por favor, digite um e-mail.', Colors.orange);
      return;
    }

    if (!emailDigitado.contains('@') || !emailDigitado.contains('.')) {
      _mostrarSnack('E-mail inválido. Verifique se tem @ e .', Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dbService = DatabaseService();
      final usuario = await dbService.getUsuarioPorEmail(emailDigitado);

      if (mounted) {
        if (usuario != null) {
          // Sucesso: Vai para Home levando a mochila
          print("Usuário encontrado: ${usuario['nome_usuario']}");
          Navigator.pushReplacementNamed(
              context,
              '/home',
              arguments: usuario // <--- O passaporte
          );
        } else {
          // Falha: Vai para Cadastro levando o e-mail
          print("E-mail não encontrado. Redirecionando para cadastro...");
          Navigator.pushNamed(
            context,
            '/cadastro',
            arguments: emailDigitado,
          );
        }
      }
    } catch (e) {
      print('Erro na verificação: $e');
      _mostrarSnack('Erro de conexão: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _mostrarSnack(String msg, Color cor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: cor),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar limpa ou com título discreto
      appBar: AppBar(title: const Text("Acesso do Voluntário(a)")),
      body: Center( // Centraliza tudo verticalmente
        child: SingleChildScrollView( // Evita erro de tela pequena/teclado
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center, // Centraliza horizontalmente
            children: [
              // === ÁREA DO LOGO ===
              Container(
                constraints: const BoxConstraints(maxHeight: 180), // Limite de altura
                child: Image.asset(
                  'assets/icon/logo_semfundo.png', // Caminho do seu logo
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    // Fallback caso a imagem não carregue
                    return const Icon(Icons.shield_moon, size: 100, color: Colors.purple);
                  },
                ),
              ),

              const SizedBox(height: 32),

              // Texto de boas-vindas
              Text(
                "Bem-vindo(a)",
                style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).primaryColor
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                "Informe seu e-mail para acessar e/ou cadastrar usuário.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),

              const SizedBox(height: 32),

              // Campo de Email
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "E-mail",
                  hintText: "exemplo@email.com",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.email_outlined),
                ),
              ),

              const SizedBox(height: 24),

              // Botão Iniciar
              SizedBox(
                width: double.infinity, // Botão largura total
                height: 55,
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : ElevatedButton(
                  onPressed: _verificarEmailNoBanco,
                  style: ElevatedButton.styleFrom(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)
                    ),
                  ),
                  child: const Text("ENTRAR/CADASTRAR", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}