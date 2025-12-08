import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
// Certifique-se que o caminho do import está correto para o seu projeto
import 'package:aplicacao/services/database.dart';

class AgendarSessao extends StatefulWidget {
  const AgendarSessao({super.key});

  @override
  State<AgendarSessao> createState() => _AgendarSessaoState();
}

class _AgendarSessaoState extends State<AgendarSessao> {
  // Controllers
  final nomeController = TextEditingController();
  final contatoController = TextEditingController();
  final numSessaoController = TextEditingController();

  DateTime? dataSelecionada;
  TimeOfDay? horarioSelecionado;

  bool _isLoading = false;
  Map<String, dynamic>? usuarioLogado;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    // PULO DO GATO: O argumento agora pode ser um Map complexo!
    // Pode vir só o usuário OU um pacote completo com dados pré-preenchidos.
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args is Map<String, dynamic>) {
      // Verifica se é o pacote completo (vindo do botão "Agendar Nova")
      if (args.containsKey('preencher_automatico')) {
        usuarioLogado = args['usuario'];

        // Pré-preenche os campos se ainda estiverem vazios
        if (nomeController.text.isEmpty) {
          nomeController.text = args['nome_assistida'] ?? '';
          contatoController.text = args['contato_assistida'] ?? '';
          numSessaoController.text = args['proxima_sessao'].toString();
        }
      } else {
        // Caso padrão (vindo da Home): só tem o usuário
        usuarioLogado = args;
      }
    }
  }

  // Função para escolher data
  Future<void> selecionarData() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => dataSelecionada = picked);
  }

  // Função para escolher horário
  Future<void> selecionarHorario() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 14, minute: 0),
    );
    if (picked != null) setState(() => horarioSelecionado = picked);
  }

  Future<void> _salvarTudo() async {
    // Validações Básicas
    if (nomeController.text.isEmpty ||
        numSessaoController.text.isEmpty ||
        dataSelecionada == null ||
        horarioSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Preencha todos os campos obrigatórios!")),
      );
      return;
    }

    if (usuarioLogado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erro: Usuário não identificado. Faça login novamente.")),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final dbService = DatabaseService();

      // Chama o método cascata
      await dbService.realizarAgendamentoCompleto(
        idUsuario: usuarioLogado!['id_usuario'],
        nomeAssistida: nomeController.text.trim(),
        contatoAssistida: contatoController.text.trim(),
        numeroSessao: int.parse(numSessaoController.text),
        dataSessao: dataSelecionada!,
        horarioSessao: horarioSelecionado!,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Sessão e Assistida salvas com sucesso! 🚀"),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context); // Volta para a tela anterior
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erro ao salvar: $e"), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Agendar Sessão")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Dados da Assistida", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),

            TextField(
              controller: nomeController,
              decoration: const InputDecoration(labelText: "Nome do Paciente", border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: contatoController,
              decoration: const InputDecoration(labelText: "Contato", border: OutlineInputBorder()),
              keyboardType: TextInputType.phone,
            ),

            const SizedBox(height: 24),
            const Divider(),
            const Text("Dados da Sessão", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),

            TextField(
              controller: numSessaoController,
              decoration: const InputDecoration(labelText: "Numero da Sessão", border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: selecionarData,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(dataSelecionada == null
                        ? "Escolher Data"
                        : "${dataSelecionada!.day}/${dataSelecionada!.month}/${dataSelecionada!.year}"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: selecionarHorario,
                    icon: const Icon(Icons.access_time),
                    label: Text(horarioSelecionado == null
                        ? "Horário"
                        : horarioSelecionado!.format(context)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            SizedBox(
              height: 55,
              width: double.infinity,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _salvarTudo,
                child: const Text("Agendar Sessão"),
              ),
            ),
          ],
        ),
      ),
    );
  }
}