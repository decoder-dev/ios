// SPDX-License-Identifier: AGPL-3.0-or-later

document.addEventListener('DOMContentLoaded', () => {
	const page = document.getElementById('decodersecure-bark-pair')
	if (!page) {
		return
	}

	const form = document.getElementById('decodersecure-bark-form')
	const key = document.getElementById('decodersecure-bark-key')
	const test = document.getElementById('decodersecure-bark-test')
	const disable = document.getElementById('decodersecure-bark-disable')
	const status = document.getElementById('decodersecure-bark-status')
	const submit = form.querySelector('button')
	let enabled = page.dataset.enabled === '1'

	function refreshControls(busy) {
		submit.disabled = busy
		test.disabled = busy || !enabled
		disable.disabled = busy || !enabled
	}

	async function send(action, body = {}) {
		refreshControls(true)
		status.textContent = 'Обработка…'
		try {
			const response = await fetch(OC.generateUrl('/apps/decodersecure_bark/pair/' + action), {
				method: 'POST',
				headers: { 'Content-Type': 'application/json', requesttoken: OC.requestToken },
				body: JSON.stringify(body),
				redirect: 'error',
			})
			const result = await response.json()
			if (response.ok) {
				enabled = result.enabled
			}
			status.textContent = result.message || 'Не удалось выполнить запрос.'
		} catch {
			status.textContent = 'Не удалось связаться с Nextcloud. Обнови страницу и попробуй снова.'
		} finally {
			refreshControls(false)
		}
	}

	form.addEventListener('submit', (event) => {
		event.preventDefault()
		const value = key.value
		key.value = ''
		send('enable', { key: value })
	})
	test.addEventListener('click', () => send('test'))
	disable.addEventListener('click', () => send('disable'))

	refreshControls(false)
	status.textContent = enabled ? 'Bark подключён.' : 'Bark не подключён.'
})
