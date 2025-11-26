{include file='globalheader.tpl'}

<div class="container my-5">
    <div class="card shadow-sm border-0 rounded-3">
        <div class="card-header bg-primary text-white text-center fw-bold">
            Filtro de Relatório
        </div>

        <div class="card-body">
            <form id="filtroRelatorio" class="row g-3 justify-content-center">

                <!-- Ano -->
                <div class="col-md-3">
                    <label for="ano" class="form-label">Ano</label>
                    <select class="form-select" id="ano" name="ano">
                        <option value="2025" selected>2025</option>
                        <option value="2024">2024</option>
                        <option value="2023">2023</option>
                    </select>
                </div>

                <!-- Semestre -->
                <div class="col-md-3">
                    <label for="semestre" class="form-label">Semestre</label>
                    <select class="form-select" id="semestre" name="semestre">
                        <option value="1">1º Semestre</option>
                        <option value="2">2º Semestre</option>
                    </select>
                </div>

                <!-- Botão -->
                <div class="col-md-3 d-flex align-items-end">
                    <button type="button" class="btn btn-primary w-100" id="gerarPDF">
                        Gerar Relatório (PDF)
                    </button>
                </div>
            </form>
        </div>

        <div class="card-footer text-center text-muted small">
            Selecione o ano e o semestre antes de gerar o relatório.
        </div>
    </div>
</div>



{* <div class="container-fluid">
    <table id="minhaTabela" class="table table-bordered w-100">
        <tbody>
            <tr>
                <td class="text-white bg-dark text-center align-middle">
                    SEGUNDA-FEIRA
                </td>
                <td class="p-0">
                    <table class="table table-bordered text-center align-middle mb-0 bg-white w-100">
                        <tbody>
                            <tr>
                                <th colspan="2">Manhã</th>
                                <th colspan="2">Tarde</th>
                                <th colspan="2">Noite</th>
                            </tr>
                            <tr>
                                <td>Clínicas / Salas</td>
                                <td>Atividades</td>
                                <td>Clínicas / Salas</td>
                                <td>Atividades</td>
                                <td>Clínicas / Salas</td>
                                <td>Atividades</td>
                            </tr>
                            <tr>
                                <td>Dentística</td>
                                <td>Datas</td>
                                <td>Ortodontia</td>
                                <td>Datas</td>
                                <td>Laboratório</td>
                                <td>Datas</td>
                            </tr>
                            <tr>
                                <td>&nbsp;</td>
                                <td>&nbsp;</td>
                                <td>&nbsp;</td>
                                <td>&nbsp;</td>
                                <td>&nbsp;</td>
                                <td>&nbsp;</td>
                            </tr>
                        </tbody>
                    </table>
                </td>
            </tr>
        </tbody>
    </table>
</div> *}


{include file="javascript-includes.tpl"}

<!-- jsPDF + autoTable -->
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf/2.5.1/jspdf.umd.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf-autotable/3.5.28/jspdf.plugin.autotable.min.js"></script>

{literal}
    <script>
        document.getElementById('gerarPDF').addEventListener('click', function() {
            const ano = document.getElementById('ano').value;
            const semestre = document.getElementById('semestre').value;

            fetch('relatorio_semestral_agendamentos.php?action=getDados', {
                    method: 'POST',
                    headers: { 'Content-Type': 'application/json' },
                    body: JSON.stringify({ ano, semestre })
                })
                .then(res => res.json())
                .then(dados => {

                    console.log("Dados:", dados);

                    if (dados.msg && dados.msg === 'Nenhum agendamento encontrado.') {
                        alert("Nenhum agendamento encontrado para esse semestre.");
                        return;
                    }

                    const { jsPDF } = window.jspdf;
                    const doc = new jsPDF({ orientation: 'landscape' });

                    // Agrupa reservas por dia da semana (0=segunda → 4=sexta)
                    const reservasPorDia = [
                        [],
                        [],
                        [],
                        [],
                        []
                    ];
                    dados.forEach(item => {
                        if (item.weekday >= 0 && item.weekday <= 4) {
                            reservasPorDia[item.weekday].push(item);
                        }
                    });

                    const diasSemana = [
                        'SEGUNDA-FEIRA',
                        'TERÇA-FEIRA',
                        'QUARTA-FEIRA',
                        'QUINTA-FEIRA',
                        'SEXTA-FEIRA'
                    ];

                    diasSemana.forEach((nomeDia, index) => {
                        const reservas = reservasPorDia[index];
                        if (reservas.length === 0) return;

                        if (index > 0) doc.addPage();

                        // Cabeçalho do PDF
                        doc.setFontSize(14);
                        doc.setFont('helvetica', 'bold');
                        doc.text(`Relatório Semestral de Agendamentos - ${ano} / Semestre ${semestre}`, 90, 15);

                        // Separa por período usando start_date
                        const manha = [];
                        const tarde = [];
                        const noite = [];

                        reservas.forEach(item => {
                            const hora = new Date(item.start_date).getHours();
                            if (hora >= 6 && hora < 12) manha.push(item);
                            else if (hora >= 12 && hora < 18) tarde.push(item);
                            else if (hora >= 18 && hora <= 23) noite.push(item);
                        });

                        // Agrupa por series_id dentro de cada período
                        function agruparPorSerie(lista) {
                            const grupos = {};
                            lista.forEach(item => {
                                if (!grupos[item.series_id]) grupos[item.series_id] = [];
                                grupos[item.series_id].push(item);
                            });
                            return Object.values(grupos);
                        }

                        const gruposManha = agruparPorSerie(manha);
                        const gruposTarde = agruparPorSerie(tarde);
                        const gruposNoite = agruparPorSerie(noite);

                        // Determina o número máximo de linhas
                        const numLinhas = Math.max(gruposManha.length, gruposTarde.length, gruposNoite
                            .length);
                        const body = [];

                        // for (let i = 0; i < numLinhas; i++) {
                        //     const celulaManha = gruposManha[i] ?
                        //         gruposManha[i]
                        //         .map(item => {
                        //             return [
                        //                 { text: item.titulo, styles: { fontStyle: 'bold' } } +
                        //                 ' | ' + item.datas + ' | ' + item.resource_name +
                        //                 ' | ' + item.schedule_name
                        //             ];
                        //         })
                        //         .join('\n') :
                        //         '';

                        //     const celulaTarde = gruposTarde[i] ?
                        //         gruposTarde[i]
                        //         .map(item => {
                        //             return [
                        //                 { text: item.titulo, styles: { fontStyle: 'bold' } } +
                        //                 ' | ' + item.datas + ' | ' + item.resource_name +
                        //                 ' | ' + item.schedule_name
                        //             ];
                        //         })
                        //         .join('\n') :
                        //         '';

                        //     const celulaNoite = gruposNoite[i] ?
                        //         gruposNoite[i]
                        //         .map(item => {
                        //             return [
                        //                 { text: item.titulo, styles: { fontStyle: 'bold' } } +
                        //                 ' | ' + item.datas + ' | ' + item.resource_name +
                        //                 ' | ' + item.schedule_name
                        //             ];
                        //         })
                        //         .join('\n') :
                        //         '';

                        //     body.push([celulaManha, celulaTarde, celulaNoite]);
                        // }

                        for (let i = 0; i < numLinhas; i++) {
                            const celulaManha = gruposManha[i] ?
                                gruposManha[i]
                                .map(item => `${item.titulo} | ${item.datas}`) // só título e datas
                                .join('\n') :
                                '';

                            const recursoManha = gruposManha[i] ?
                                gruposManha[i]
                                .map(item => item.resource_name) // recurso separado
                                .join('\n') :
                                '';

                            const celulaTarde = gruposTarde[i] ?
                                gruposTarde[i]
                                .map(item => `${item.titulo} | ${item.datas}`)
                                .join('\n') :
                                '';

                            const recursoTarde = gruposTarde[i] ?
                                gruposTarde[i]
                                .map(item => item.resource_name)
                                .join('\n') :
                                '';

                            const celulaNoite = gruposNoite[i] ?
                                gruposNoite[i]
                                .map(item => `${item.titulo} | ${item.datas}`)
                                .join('\n') :
                                '';

                            const recursoNoite = gruposNoite[i] ?
                                gruposNoite[i]
                                .map(item => item.resource_name)
                                .join('\n') :
                                '';

                            // Monta a linha com a célula do recurso ao lado de cada período
                            body.push([
                                celulaManha, recursoManha, // manhã
                                celulaTarde, recursoTarde, // tarde
                                celulaNoite, recursoNoite // noite
                            ]);
                        }


                        // Cabeçalho da tabela
                        const head = [
                            [{
                                content: nomeDia,
                                colSpan: 6, // abrange todas as 6 colunas
                                styles: {
                                    halign: 'center',
                                    fontStyle: 'bold',
                                    fillColor: [180, 50, 50],
                                    textColor: 255
                                }
                            }],
                            [{
                                    content: 'Manhã',
                                    colSpan: 2, // pai das duas células abaixo
                                    styles: { fontStyle: 'bold', halign: 'center' }
                                },
                                {
                                    content: 'Tarde',
                                    colSpan: 2,
                                    styles: { fontStyle: 'bold', halign: 'center' }
                                },
                                {
                                    content: 'Noite',
                                    colSpan: 2,
                                    styles: { fontStyle: 'bold', halign: 'center' }
                                }
                            ],
                        ];

                        // pega margens e largura da página do próprio doc
                        const pageWidth = doc.internal.pageSize.getWidth();
                        const margins = doc.internal.pageSize.getMargins ? doc.internal.pageSize.getMargins() : { left: 10, right: 10 };

                        const usableWidth = pageWidth - (margins.left || 0) - (margins.right || 0);
                        const colWidth = usableWidth / 6; // 6 colunas iguais

                        // Gera tabela
                        doc.autoTable({
                            head: head,
                            body: body,
                            theme: 'grid',
                            startY: 30,
                            tableWidth: usableWidth,
                            styles: {
                                fontSize: 8,
                                fontStyle: 'bold',
                                cellPadding: 3,
                                valign: 'middle',
                                halign: 'left',
                                lineWidth: 0.3,
                                lineColor: 0,
                                overflow: 'linebreak'
                            },
                            headStyles: {
                                fillColor: [41, 128, 185],
                                textColor: 255,
                                halign: 'center'
                            },
                            // 🔧 Aqui definimos as larguras fixas e proporcionais
                            columnStyles: {
                                0: { cellWidth: colWidth  }, // manhã
                                1: { cellWidth: colWidth  },
                                2: { cellWidth: colWidth  }, // tarde
                                3: { cellWidth: colWidth  },
                                4: { cellWidth: colWidth  }, // noite
                                5: { cellWidth: colWidth  }
                            },
                            tableWidth: '100%', // Faz o autoTable ocupar toda a largura da tabela
                            didParseCell: function(data) {
                                if (data.section === 'head') {
                                    data.cell.styles.lineWidth = 0.3;
                                    data.cell.styles.lineColor = 0;
                                }
                            }
                        });

                    });

                    window.open(doc.output('bloburl'));
                })
                .catch(err => console.error("Erro ao gerar PDF:", err));
        });



        // Função auxiliar para combinar hora + título
        function formatarDataHoraTitulo(item) {
            const hora = formatarHora(item.start_date);
            const dataInicio = formatarDataCurta(item.start_date);
            const dataFim = formatarDataCurta(item.end_date);
            return `${hora} - ${item.title} - de ${dataInicio} a ${dataFim}`;
        }


        // Formata hora "2025-08-05 10:00:00" → "10:00"
        function formatarHora(dataHoraStr) {
            const data = new Date(dataHoraStr);
            return data.toLocaleTimeString('pt-BR', { hour: '2-digit', minute: '2-digit', hour12: false });
        }

        // Função para formatar data → "13 / 10"
        function formatarDataCurta(dataHoraStr) {
            const data = new Date(dataHoraStr);
            const dia = String(data.getDate()).padStart(2, '0');
            const mes = String(data.getMonth() + 1).padStart(2, '0');
            return `${dia} / ${mes}`;
        }
    </script>
{/literal}




{include file='globalfooter.tpl'}