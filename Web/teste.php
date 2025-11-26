<?php

define('ROOT_DIR', '../');
require_once(ROOT_DIR . 'Pages/TestePage.php');
// require_once(ROOT_DIR . 'Pages/DashboardPage.php');

$page = new TestePage();
$page->PageLoad();
