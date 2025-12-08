import 'package:flutter/material.dart';
// Ajuste o caminho do import se necessário
import '../services/database.dart';

class GestaoPage extends StatefulWidget {
  const GestaoPage({super.key});

  @override
  State<GestaoPage> createState() => _GestaoPageState();
}

class _GestaoPageState extends State<GestaoPage> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _usuarios = [];
  List<Map<String, dynamic>> _assistidas = [];

  @override
  void initState() {
    super.initState();
    _carregarDadosAdmin();
  }

  // Busca todos os dados necessários para o painel
  Future<void> _carregarDadosAdmin() async {
    setState(() => _isLoading = true);
    try {
      final db = DatabaseService();
      // Carregamento paralelo para ser mais rápido
      final users = await db.getAllUsuarios();
      final assists = await db.getAllAssistidasAdmin();

      if (mounted) {
        setState(() {
          _usuarios = users;
          _assistidas = assists;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Erro admin: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ===========================================================================
  // LÓGICA DE USUÁRIOS (Promover a Admin)
  // ===========================================================================
  Future<void> _promoverUsuario(int idUsuario, String nome) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirmar Promoção"),
        content: Text("Deseja dar acesso de ADMIN para $nome?\nEssa ação concede poder total ao usuário."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancelar")),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber),
            child: const Text("Sim, Promover"),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      setState(() => _isLoading = true);
      try {
        await DatabaseService().promoverParaAdmin(idUsuario);
        _mostrarSnack("Usuário promovido com sucesso! 👑", Colors.green);
        _carregarDadosAdmin(); // Recarrega a lista
      } catch (e) {
        _mostrarSnack("Erro: $e", Colors.red);
        setState(() => _isLoading = false);
      }
    }
  }

  // ===========================================================================
  // LÓGICA DE ASSISTIDAS (Ativar/Desativar e Transferir)
  // ===========================================================================
  Future<void> _alterarStatusAtendimento(int idAssistida, bool ativo) async {
    // Feedback otimista (muda a UI antes do banco para parecer instantâneo)
    // Mas aqui vamos fazer o tradicional seguro com loading
    setState(() => _isLoading = true);
    try {
      final novoStatus = ativo ? '1' : '0';
      await DatabaseService().alterarStatusAssistida(idAssistida, novoStatus);
      _mostrarSnack("Status atualizado!", Colors.blue);
      _carregarDadosAdmin();
    } catch (e) {
      _mostrarSnack("Erro: $e", Colors.red);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _dialogoTransferir(Map<String, dynamic> assistida) async {
    int? novoIdSelecionado;
    final psicologoAtualId = assistida['id_usuario'];

    await showDialog(
      context: context,
      builder: (ctx) {
        // StatefulBuilder é necessário para o Dropdown mudar de valor dentro do Dialog
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text("Transferir Atendimento"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Paciente: ${assistida['nome']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  const Text("Selecione o novo responsável:"),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        isExpanded: true,
                        value: novoIdSelecionado,
                        hint: const Text("Escolher Psicólogo..."),
                        items: _usuarios.map((u) {
                          final isAtual = u['id_usuario'] == psicologoAtualId;
                          return DropdownMenuItem<int>(
                            value: u['id_usuario'],
                            enabled: !isAtual, // Não deixa escolher o mesmo
                            child: Text(
                              u['nome_usuario'] + (isAtual ? " (Atual)" : ""),
                              style: TextStyle(
                                color: isAtual ? Colors.grey : Colors.black,
                                fontStyle: isAtual ? FontStyle.italic : FontStyle.normal,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setStateDialog(() => novoIdSelecionado = val);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancelar")),
                ElevatedButton(
                  onPressed: novoIdSelecionado == null
                      ? null // Botão desativado se não escolheu ninguém
                      : () {
                    Navigator.pop(ctx);
                    _executarTransferencia(assistida['id_assistida'], novoIdSelecionado!);
                  },
                  child: const Text("Transferir"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _executarTransferencia(int idAssistida, int novoIdUsuario) async {
    setState(() => _isLoading = true);
    try {
      await DatabaseService().transferirAssistida(idAssistida, novoIdUsuario);
      _mostrarSnack("Assistida transferida com sucesso! 🔄", Colors.green);
      _carregarDadosAdmin();
    } catch (e) {
      _mostrarSnack("Erro ao transferir: $e", Colors.red);
      setState(() => _isLoading = false);
    }
  }

  void _mostrarSnack(String msg, Color cor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: cor));
  }

  // ===========================================================================
  // CONSTRUÇÃO DA TELA (BUILD)
  // ===========================================================================
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2, // 2 Abas
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Painel de Gestão"),
          backgroundColor: const Color(0xFF212121), // Preto/Cinza escuro para diferenciar da Home normal
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Colors.amber, // Destaque dourado
            labelColor: Colors.amber,
            unselectedLabelColor: Colors.grey,
            tabs: [
              Tab(icon: Icon(Icons.badge), text: "Voluntários(as) Registrados"),
              Tab(icon: Icon(Icons.people), text: "Assistidas Registradas"),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : TabBarView(
          children: [
            // --- ABA 1: LISTA DE USUÁRIOS ---
            _usuarios.isEmpty
                ? const Center(child: Text("Nenhum usuário encontrado."))
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _usuarios.length,
              itemBuilder: (ctx, index) {
                final u = _usuarios[index];
                // O banco pode retornar 1 (int) ou "1" (String), garantimos aqui
                final isAdm = u['acesso_adm'].toString() == '1';

                return Card(
                  elevation: 2,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isAdm ? Colors.amber : Colors.blueGrey,
                      child: Icon(isAdm ? Icons.star : Icons.person, color: Colors.white),
                    ),
                    title: Text(
                        u['nome_usuario'],
                        style: const TextStyle(fontWeight: FontWeight.bold)
                    ),
                    subtitle: Text(isAdm ? "Administrador" : "CRP: ${u['crp'] ?? '-'}"),
                    trailing: isAdm
                        ? const Chip(
                      label: Text("Admin", style: TextStyle(fontSize: 10)),
                      backgroundColor: Colors.amberAccent,
                      visualDensity: VisualDensity.compact,
                    )
                        : IconButton(
                      icon: const Icon(Icons.arrow_circle_up, color: Colors.green),
                      tooltip: "Promover a Admin",
                      onPressed: () => _promoverUsuario(u['id_usuario'], u['nome_usuario']),
                    ),
                  ),
                );
              },
            ),

            // --- ABA 2: LISTA DE ASSISTIDAS ---
            _assistidas.isEmpty
                ? const Center(child: Text("Nenhuma assistida cadastrada."))
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _assistidas.length,
              itemBuilder: (ctx, index) {
                final a = _assistidas[index];
                final isAtivo = a['status_atendimento'].toString() == '1';
                // Pega o nome do psicólogo do objeto aninhado tb_usuario
                final nomePsico = a['tb_usuario'] != null
                    ? a['tb_usuario']['nome_usuario']
                    : 'Sem vínculo';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                      side: BorderSide(color: isAtivo ? Colors.transparent : Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12)
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                            Icons.face_3,
                            color: isAtivo ? Theme.of(context).primaryColor : Colors.grey
                        ),
                        title: Text(
                          a['nome'],
                          style: TextStyle(
                            color: isAtivo ? Colors.black : Colors.grey,
                            decoration: isAtivo ? null : TextDecoration.lineThrough,
                          ),
                        ),
                        subtitle: Text("Responsável: $nomePsico"),
                        trailing: Switch(
                          value: isAtivo,
                          activeColor: Colors.green,
                          onChanged: (val) => _alterarStatusAtendimento(a['id_assistida'], val),
                        ),
                      ),

                      // Botão de Transferir (Só aparece se estiver ativo)
                      if (isAtivo)
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey[50],
                            borderRadius: const BorderRadius.only(
                              bottomLeft: Radius.circular(12),
                              bottomRight: Radius.circular(12),
                            ),
                          ),
                          child: TextButton.icon(
                            onPressed: () => _dialogoTransferir(a),
                            icon: const Icon(Icons.swap_horiz, size: 18),
                            label: const Text("Transferir Atendimento"),
                            style: TextButton.styleFrom(foregroundColor: Colors.blue[700]),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}