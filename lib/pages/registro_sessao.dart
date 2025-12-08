import 'package:flutter/material.dart';
// Ajuste o caminho do import conforme sua estrutura de pastas
import 'package:aplicacao/services/database.dart';

class SessoesRegistradas extends StatefulWidget {
  const SessoesRegistradas({super.key});

  @override
  State<SessoesRegistradas> createState() => _SessoesRegistradasState();
}

class _SessoesRegistradasState extends State<SessoesRegistradas> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _historico = [];
  Map<String, dynamic>? usuarioLogado;

  // Variáveis para o Dashboard (Contadores)
  int _totalAssistidasAtivas = 0;
  int _qtdAgendadas = 0;
  int _qtdRealizadas = 0;
  int _qtdDesistencias = 0;

  // Cores Suavizadas (Pastel)
  final Color greenBg = const Color(0xFFE8F5E9);
  final Color greenText = const Color(0xFF2E7D32);
  final Color orangeBg = const Color(0xFFFFF3E0);
  final Color orangeText = const Color(0xFFEF6C00);
  final Color redBg = const Color(0xFFFFEBEE);
  final Color redText = const Color(0xFFC62828);
  final Color blueBg = const Color(0xFFE3F2FD);
  final Color blueText = const Color(0xFF1565C0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map<String, dynamic>) {
      usuarioLogado = args;
      _carregarDadosCompletos();
    }
  }

  Future<void> _carregarDadosCompletos() async {
    if (usuarioLogado == null) return;

    try {
      final db = DatabaseService();
      final idUser = usuarioLogado!['id_usuario'];

      final totalAssistidas = await db.countAssistidasAtivas(idUser);
      final historico = await db.getHistoricoSessoes(idUser);

      int agendadas = 0;
      int realizadas = 0;
      int desistencias = 0;

      for (var sessao in historico) {
        if (sessao['indicador_sessao_realizada'] == '1') {
          realizadas++;
        } else if (sessao['indicador_desistencia'] == '1') {
          desistencias++;
        } else {
          agendadas++;
        }
      }

      if (mounted) {
        setState(() {
          _totalAssistidasAtivas = totalAssistidas;
          _historico = historico;
          _qtdAgendadas = agendadas;
          _qtdRealizadas = realizadas;
          _qtdDesistencias = desistencias;
          _isLoading = false;
        });
      }
    } catch (e) {
      print("Erro ao carregar dashboard: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildInfoCard(String titulo, String valor, Color bg, Color text, IconData icone) {
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: bg.withOpacity(0.5)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icone, color: text, size: 28),
          const SizedBox(height: 8),
          Text(valor, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: text)),
          Text(titulo, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: text.withOpacity(0.8), fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  String _formatarData(String dataIso) {
    try {
      final partes = dataIso.split('T')[0].split('-');
      return "${partes[2]}/${partes[1]}/${partes[0]}";
    } catch (e) {
      return dataIso;
    }
  }

  @override
  Widget build(BuildContext context) {
    final double larguraTela = MediaQuery.of(context).size.width;
    final int colunas = larguraTela > 600 ? 4 : 2;
    final double ratio = larguraTela > 600 ? 2.0 : 1.5;

    return Scaffold(
      appBar: AppBar(title: const Text("Painel de Sessões")),
      backgroundColor: Colors.white,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // === ÁREA 1: DASHBOARD ===
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: GridView.count(
              crossAxisCount: colunas,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: ratio,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                _buildInfoCard("Atendimentos", "$_totalAssistidasAtivas", blueBg, blueText, Icons.people),
                _buildInfoCard("Agendadas", "$_qtdAgendadas", orangeBg, orangeText, Icons.calendar_month),
                _buildInfoCard("Realizadas", "$_qtdRealizadas", greenBg, greenText, Icons.check_circle),
                _buildInfoCard("Desistências", "$_qtdDesistencias", redBg, redText, Icons.cancel),
              ],
            ),
          ),

          const Divider(height: 1),

          // === ÁREA 2: LISTA DETALHADA ===
          Expanded(
            child: _historico.isEmpty
                ? const Center(child: Text("Nenhum registro encontrado."))
                : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _historico.length,
              itemBuilder: (context, index) {
                final sessao = _historico[index];
                final assistida = sessao['tb_assistida'];
                final nome = assistida != null ? assistida['nome'] : 'Desconhecido';
                final contato = assistida != null ? assistida['contato'] : '-';

                final bool isRealizada = sessao['indicador_sessao_realizada'] == '1';
                final bool isDesistencia = sessao['indicador_desistencia'] == '1';
                final bool isPendente = !isRealizada && !isDesistencia;

                // Pega o número da sessão (se vier null, assume 0)
                final int numeroSessao = sessao['numero_sessao'] ?? 0;
                // Calcula a próxima sessão (para o botão de agendar)
                int proximaSessaoNum = numeroSessao + 1;

                Color chipBg = orangeBg;
                Color chipText = orangeText;
                String statusLabel = "Pendente";

                if (isRealizada) {
                  chipBg = greenBg;
                  chipText = greenText;
                  statusLabel = "Realizada";
                } else if (isDesistencia) {
                  chipBg = redBg;
                  chipText = redText;
                  statusLabel = "Desistência";
                }

                return Card(
                  elevation: 0,
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Nome com destaque
                            Text(
                                nome,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)
                            ),
                            // Status Chip
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: chipBg,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                statusLabel,
                                style: TextStyle(color: chipText, fontWeight: FontWeight.bold, fontSize: 12),
                              ),
                            )
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Linha de Detalhes (Contato + Número da Sessão)
                        Row(
                          children: [
                            Icon(Icons.tag, size: 14, color: Theme.of(context).primaryColor),
                            const SizedBox(width: 4),
                            // AQUI ESTÁ O NÚMERO DA SESSÃO! 👇
                            Text(
                                "Sessão: #$numeroSessao",
                                style: TextStyle(fontWeight: FontWeight.bold, color: Theme.of(context).primaryColor)
                            ),
                            const SizedBox(width: 16),
                            Icon(Icons.phone, size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text(contato, style: TextStyle(color: Colors.grey[600])),
                          ],
                        ),
                        const SizedBox(height: 4),

                        // Data e Hora
                        Row(
                          children: [
                            Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                            const SizedBox(width: 4),
                            Text("${_formatarData(sessao['data_sessao'])} - ${sessao['horario_sessao']}", style: TextStyle(color: Colors.grey[600])),
                          ],
                        ),

                        if (!isPendente) ...[
                          const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Divider()),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(
                                    context,
                                    '/agendar',
                                    arguments: {
                                      'preencher_automatico': true,
                                      'usuario': usuarioLogado,
                                      'nome_assistida': nome,
                                      'contato_assistida': contato,
                                      'proxima_sessao': proximaSessaoNum
                                    }
                                );
                              },
                              icon: const Icon(Icons.add_circle_outline),
                              label: const Text("Agendar nova sessão"),
                              style: TextButton.styleFrom(foregroundColor: Theme.of(context).primaryColor),
                            ),
                          )
                        ]
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}