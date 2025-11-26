<?php

define('ROOT_DIR', '../');
require_once(ROOT_DIR . 'Pages/RelatorioSemestralAgendamentosPage.php');

// var_dump('Estamos em Pages/relatorio_semestral_agendamentos.php');
// die();

$page = new RelatorioSemestralAgendamentosPage();
$page->PageLoad();
