<?php

declare(strict_types=1);

// SPDX-License-Identifier: AGPL-3.0-or-later

return [
	'routes' => [
		['name' => 'pairing#page', 'url' => '/pair', 'verb' => 'GET'],
		['name' => 'pairing#enable', 'url' => '/pair/enable', 'verb' => 'POST'],
		['name' => 'pairing#test', 'url' => '/pair/test', 'verb' => 'POST'],
		['name' => 'pairing#disable', 'url' => '/pair/disable', 'verb' => 'POST'],
	],
];
