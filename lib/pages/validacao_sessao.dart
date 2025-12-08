import 'package:flutter/material.dart';
// Ajuste o caminho do import conforme sua estrutura
import '../services/database.dart';

class ValidarSessao extends StatefulWidget {
  const ValidarSessao({super.key});

  @override
  State<ValidarSessao> createState() => _ValidarSessaoState();
}

class _ValidarSessaoState extends State<ValidarSessao> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _listaSessoes = [];
  Map<String, dynamic>? usuarioLogado;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Recupera o usuário da "mochila"
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      usuarioLogado = args;
      _carregarSessoes();
    }
  }

  Future<void> _carregarSessoes() async {
    if (usuarioLogado == null) return;

    try {
      final db = DatabaseService();
      // Busca apenas sessões pendentes de assistidas ATIVAS (status=1)
      final sessoes = await db.getSessoesPendentes(usuarioLogado!['id_usuario']);

      if (mounted) {
        setState(() {
          _listaSessoes = sessoes;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Erro: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Função genérica para atualizar o status e remover da lista visualmente
  Future<void> _processarSessao(int idSessao, bool foiRealizada) async {
    setState(() => _isLoading = true);
    final db = DatabaseService();

    try {
      if (foiRealizada) {
        await db.marcarSessaoRealizada(idSessao);
        _mostrarSnack("Sessão confirmada com sucesso! ✅", Colors.green);
      } else {
        await db.registrarDesistencia(idSessao);
        _mostrarSnack("Desistência registrada. ⚠️", Colors.orange);
      }

      // Remove o item da lista localmente
      setState(() {
        _listaSessoes.removeWhere((sessao) => sessao['id_sessao'] == idSessao);
        _isLoading = false;
      });

    } catch (e) {
      _mostrarSnack("Erro ao atualizar: $e", Colors.red);
      setState(() => _isLoading = false);
    }
  }

  void _mostrarSnack(String msg, Color cor) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: cor),
    );
  }

  // Função auxiliar para formatar a data
  String _formatarData(String dataIso) {
    try {
      final partes = dataIso.split('T')[0].split('-');
      return "${partes[2]}/${partes[1]}/${partes[0]}"; // DD/MM/AAAA
    } catch (e) {
      return dataIso;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Validar Sessões")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _listaSessoes.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.check_circle_outline, size: 80, color: Colors.green),
            SizedBox(height: 10),
            Text("Tudo em dia! Nenhuma sessão pendente."),
          ],
        ),
      )
          : ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _listaSessoes.length,
        itemBuilder: (context, index) {
          final sessao = _listaSessoes[index];
          final assistida = sessao['tb_assistida'];
          final nomePaciente = assistida != null ? assistida['nome'] : 'Desconhecido';

          return Card(
            elevation: 4,
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Cabeçalho do Card
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Sessão #${sessao['numero_sessao']}",
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.blue),
                      ),
                      Chip(
                        label: Text(_formatarData(sessao['data_sessao'])),
                        backgroundColor: Colors.blue.shade50,
                      ),
                    ],
                  ),

                  const SizedBox(height: 8),

                  // Dados do Paciente e Hora
                  Text(
                    "Paciente: $nomePaciente",
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    "Horário: ${sessao['horario_sessao']}",
                    style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                  ),

                  const Divider(height: 30),

                  // Botões de Ação
                  Row(
                    children: [
                      // Botão Desistência
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _processarSessao(sessao['id_sessao'], false),
                          icon: const Icon(Icons.close, color: Colors.red),
                          label: const Text("Desistência", style: TextStyle(color: Colors.red)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Colors.red),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Botão Realizada
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _processarSessao(sessao['id_sessao'], true),
                          icon: const Icon(Icons.check),
                          label: const Text("Realizada"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}