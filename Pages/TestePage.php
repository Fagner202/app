<?php

require_once(ROOT_DIR . 'Pages/SecurePage.php');

class TestePage extends SecurePage
{
    public function __construct()
    {

        parent::__construct('Pagina de Teste');
    }

    public function PageLoad()
    {
        // var_dump('Carregou a página de teste!');
        // die();
        // Pode passar variáveis para a view
        $this->Set('mensagem', 'Olá, esta é uma view de teste!');
        
        // Renderiza o template
        $this->Display('teste.tpl');
        // $this->Display('error.tpl');
    }
}
