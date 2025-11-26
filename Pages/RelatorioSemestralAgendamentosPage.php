<?php
require_once(ROOT_DIR . 'Pages/SecurePage.php');

class RelatorioSemestralAgendamentosPage extends SecurePage
{
    public function __construct()
    {
        parent::__construct('Relatório Semestral de Agendamentos');
    }

    public function PageLoad()
    {
        // Se for AJAX (via ?action=getDados), responde com JSON
        if (isset($_GET['action']) && $_GET['action'] === 'getDados') {
            $this->ResponderComDados();
            exit;
        }

        // Fluxo normal (carregar página)
        $this->Set('mensagem', 'Aqui será exibido o relatório semestral de agendamentos!');
        $this->Display('relatorio_semestral_agendamentos.tpl');
    }

    /**
     * Responde com dados em formato JSON.
     *
     * É executado quando a requisição AJAX é feita com action=getDados.
     *
     * @return void
     */

    private function ResponderComDados()
    {
        // Recebe os dados enviados via fetch (JSON)
        $input = json_decode(file_get_contents('php://input'), true);

        $ano = $input['ano'] ?? date('Y');
        $semestre = $input['semestre'] ?? 1;
        $schedule = $input['schedule'] ?? '';

        // Define o intervalo de datas com base no semestre
        if ($semestre == 1) {
            $dataInicio = "$ano-01-01 00:00:00";
            $dataFim = "$ano-06-30 23:59:59";
        } else {
            $dataInicio = "$ano-07-01 00:00:00";
            $dataFim = "$ano-12-31 23:59:59";
        }

        $database = ServiceLocator::GetDatabase();

        // Consulta base
        $sql = "SELECT
                ri.reservation_instance_id,
                ri.start_date,
                ri.end_date,
                ri.reference_number,
                rr.series_id,
                r.resource_id,
                r.name AS resource_name,
                s.schedule_id,
                s.name AS schedule_name,
                rs.title,
                WEEKDAY(ri.start_date) AS weekday
            FROM reservation_instances ri
            INNER JOIN reservation_resources rr
                ON ri.series_id = rr.series_id
            INNER JOIN resources r
                ON rr.resource_id = r.resource_id
            INNER JOIN schedules s
                ON r.schedule_id = s.schedule_id
            INNER JOIN reservation_series rs
                ON rr.series_id = rs.series_id
            WHERE ri.start_date BETWEEN :dataInicio AND :dataFim AND rs.status_id = 1";

        // Filtro opcional de schedule
        if (!empty($schedule)) {
            $sql .= " AND s.schedule_id = :schedule";
        }

        // Ordenação final
        $sql .= " ORDER BY ri.start_date ASC";

        // Cria comando SQL
        $command = new SqlCommand($sql);

        // Adiciona parâmetros
        $command->AddParameter(new Parameter(':dataInicio', $dataInicio));
        $command->AddParameter(new Parameter(':dataFim', $dataFim));

        if (!empty($schedule)) {
            $command->AddParameter(new Parameter(':schedule', $schedule));
        }

        // Executa a query
        $reader = $database->Query($command);

        // Monta o resultado agrupando por series_id
        $resultsTemp = [];
        while ($row = $reader->GetRow()) {
            $seriesId = $row['series_id'];

            // Se ainda não existir, cria o agrupamento
            if (!isset($resultsTemp[$seriesId])) {
                $resultsTemp[$seriesId] = [
                    'series_id' => $seriesId,
                    'title' => $row['title'],
                    'resource_name' => $row['resource_name'],
                    'schedule_name' => $row['schedule_name'],
                    'weekday' => $row['weekday'],
                    'dates' => [], // armazena as datas
                    'start_date' => $row['start_date']
                ];
            }

            // Adiciona a data formatada ao agrupamento
            $resultsTemp[$seriesId]['dates'][] = date('d/m', strtotime($row['start_date']));
        }

        // Converte o array associativo em um simples
        $results = array_values($resultsTemp);

        // Monta uma string única com todas as datas
        foreach ($results as &$item) {
            $item['titulo'] = $item['title'];                     // só o título
            $item['datas'] = implode(', ', $item['dates']);       // só as datas
        }

        if (empty($results)) {
            $results = [
                'msg' => 'Nenhum agendamento encontrado.'
            ];
        }

        // Retorna JSON
        header('Content-Type: application/json');
        echo json_encode($results, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);
        exit;
    }
}
