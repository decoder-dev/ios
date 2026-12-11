<?php
// SPDX-License-Identifier: AGPL-3.0-or-later
?>
<section class="section" id="decodersecure-bark-pair" data-enabled="<?php p($_['enabled'] ? '1' : '0'); ?>">
	<h2>Уведомления DecoderSecure</h2>
	<p>Скопируй ключ устройства из приложения Bark на iPhone. Nextcloud будет отправлять общие уведомления о сообщениях и звонках без текста переписки.</p>
	<form id="decodersecure-bark-form">
		<label for="decodersecure-bark-key">Ключ устройства Bark</label>
		<input type="password" id="decodersecure-bark-key" required maxlength="128" autocomplete="off" autocapitalize="off" spellcheck="false">
		<button type="submit" class="primary">Подключить и отправить тест</button>
	</form>
	<p>
		<button type="button" id="decodersecure-bark-test">Отправить тест</button>
		<button type="button" id="decodersecure-bark-disable">Отключить</button>
	</p>
	<p id="decodersecure-bark-status" role="status"></p>
</section>
