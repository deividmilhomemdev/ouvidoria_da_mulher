import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? usuarioLogado;
  // Variável para saber se é chefe ou não
  bool _isAdmin = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      setState(() {
        usuarioLogado = args;
        // VERIFICAÇÃO DE PODER ⚡
        final acesso = args['acesso_adm'];
        if (acesso == 1 || acesso == '1') {
          _isAdmin = true;
        } else {
          _isAdmin = false;
        }
      });
    }
  }

  void _confirmarSaida() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Sair do App"),
        content: const Text("Deseja realmente fechar o aplicativo?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              SystemNavigator.pop();
            },
            child: const Text("Sair", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Tela Principal"),
        actions: [
          IconButton(
            icon: const Icon(Icons.exit_to_app),
            tooltip: "Fechar Aplicativo",
            onPressed: _confirmarSaida,
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Bem-vindo(a),", style: TextStyle(fontSize: 20, color: Colors.grey)),
              Text(
                usuarioLogado != null ? "${usuarioLogado!['nome_usuario']}" : "Visitante",
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.purple),
              ),

              if (_isAdmin)
                Container(
                  margin: const EdgeInsets.only(top: 5),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8)
                  ),
                  child: const Text("ADMINISTRADOR", style: TextStyle(color: Colors.amber, fontSize: 10, fontWeight: FontWeight.bold)),
                ),

              const SizedBox(height: 10),
              const Text("Selecione uma das opções abaixo:"),
              const SizedBox(height: 30),

              // === ÁREA RESTRITA (SÓ APARECE SE FOR ADM) ===
              if (_isAdmin) ...[
                ElevatedButton.icon(
                  icon: const Icon(Icons.admin_panel_settings, color: Colors.amber),
                  label: const Text("Painel de Gestão", style: TextStyle(color: Colors.amber)),
                  onPressed: () {
                    Navigator.pushNamed(context, "/gestao");
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black87,
                    minimumSize: const Size(double.infinity, 60),
                    alignment: Alignment.centerLeft,
                  ),
                ),
                const SizedBox(height: 30),

                // CORREÇÃO AQUI 👇: Criamos uma linha divisória com texto manualmente
                Row(children: const [
                  Expanded(child: Divider(thickness: 1)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text("Menu do Usuário", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ),
                  Expanded(child: Divider(thickness: 1)),
                ]),

                const SizedBox(height: 10),
              ],
              // ===============================================

              // Botões Normais...
              ElevatedButton.icon(
                icon: const Icon(Icons.calendar_month),
                label: const Text("Agendar Sessão"),
                onPressed: () {
                  if (usuarioLogado != null) {
                    Navigator.pushNamed(context, "/agendar", arguments: usuarioLogado);
                  }
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 60), alignment: Alignment.centerLeft),
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("Validar Sessões"),
                onPressed: () {
                  Navigator.pushNamed(context, "/validar", arguments: usuarioLogado);
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 60), alignment: Alignment.centerLeft),
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                icon: const Icon(Icons.list_alt),
                label: const Text("Sessões Registradas"),
                onPressed: () {
                  Navigator.pushNamed(context, "/registradas", arguments: usuarioLogado);
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 60), alignment: Alignment.centerLeft),
              ),

              const SizedBox(height: 16),

              ElevatedButton.icon(
                icon: const Icon(Icons.info_outline),
                label: const Text("Mais Informações"),
                onPressed: () {
                  Navigator.pushNamed(context, "/informacoes");
                },
                style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 60), alignment: Alignment.centerLeft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}