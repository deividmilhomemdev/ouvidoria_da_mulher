import 'package:flutter/material.dart';
// IMPORTANTE: Ajuste o caminho abaixo para onde seu arquivo database.dart está salvo
import 'package:aplicacao/services/database.dart';

class CadastroPage extends StatefulWidget {
  const CadastroPage({super.key});

  @override
  State<CadastroPage> createState() => _CadastroPageState();
}

class _CadastroPageState extends State<CadastroPage> {
  late TextEditingController emailController;
  final nomeController = TextEditingController();
  final codigoController = TextEditingController(); // Esse será o nosso CRP

  // Variável para controlar o loading (UX Visionária: nunca deixe o usuário esperando sem feedback)
  bool _isLoading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)!.settings.arguments;
    // Segurança para garantir que não venha nulo
    final emailRecebido = (args is String) ? args : "";
    emailController = TextEditingController(text: emailRecebido);
  }

  @override
  void dispose() {
    emailController.dispose();
    nomeController.dispose();
    codigoController.dispose();
    super.dispose();
  }

  // NOVA FUNÇÃO: Onde a gravação acontece de verdade
  Future<void> _realizarCadastro() async {
    // 1. Validação básica
    if (nomeController.text.trim().isEmpty || codigoController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor, preencha todos os campos.'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // 2. Inicia o estado de carregamento
    setState(() => _isLoading = true);

    try {
      // Instancia o serviço
      final dbService = DatabaseService();

      // 3. Chama o método criarUsuario que você já construiu no database.dart
      await dbService.criarUsuario(
        email: emailController.text.trim(),
        nome: nomeController.text.trim(),
        crp: codigoController.text.trim(), // Mapeando Código -> CRP
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Cadastro realizado com sucesso! Faça login para continuar.'),
              backgroundColor: Colors.green
          ),
        );

        // Manda de volta pro Login para ele entrar certinho carregando os dados
        Navigator.pushReplacementNamed(context, '/login');
      }
    } catch (e) {
      // Tratamento de erro mais amigável
      String mensagemErro = 'Erro ao cadastrar. Tente novamente.';

      // Verifica se o erro contém código de duplicidade do Postgres (opcional, mas visionário)
      if (e.toString().contains('23505') || e.toString().contains('duplicate')) {
        mensagemErro = 'Este e-mail já está cadastrado.';
      } else {
        mensagemErro = 'Erro técnico: $e';
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(mensagemErro),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      // Para o loading independente do resultado
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Cadastro de Voluntário(a)")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView( // Adicionado para evitar erro de teclado cobrindo campos
          child: Column(
            children: [
              const Icon(Icons.person_add, size: 80, color: Colors.purple), // Ícone temático
              const SizedBox(height: 20),

              TextField(
                controller: emailController,
                readOnly: true, // Visionário: Bloqueamos o e-mail para manter a consistência com o Login
                decoration: const InputDecoration(
                  labelText: "E-mail de cadastro",
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.black12, // Visual cinza para indicar bloqueio
                  prefixIcon: Icon(Icons.email),
                  suffixIcon: Icon(Icons.lock, size: 16, color: Colors.grey), // Cadeado para indicar read-only
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: nomeController,
                textCapitalization: TextCapitalization.words, // Primeira letra maiúscula automático
                decoration: const InputDecoration(
                  labelText: "Nome completo do Voluntário(a)",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.person),
                ),
              ),
              const SizedBox(height: 16),

              TextField(
                controller: codigoController,
                decoration: const InputDecoration(
                  labelText: "Código de identificação (Registro CRP)",
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                  hintText: "Ex: 12345/GO",
                ),
              ),
              const SizedBox(height: 32),

              // Botão com Loading
              SizedBox(
                width: double.infinity,
                height: 55, // Botão um pouco mais alto para facilitar o toque
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _realizarCadastro, // Desativa o clique se estiver carregando
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).primaryColor, // Usa a cor do tema (Roxo)
                    foregroundColor: Colors.white,
                    elevation: 3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                  )
                      : const Text("FINALIZAR CADASTRO", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),

              const SizedBox(height: 16),

              TextButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.arrow_back),
                label: const Text("Voltar a tela de login"),
              )
            ],
          ),
        ),
      ),
    );
  }
}