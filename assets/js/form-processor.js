/* RMB Form Processor — shared progressive enhancement, no dependencies. */
(() => {
    'use strict';

    if (!window.fetch || !window.FormData || !window.AbortController) return;

    const messages = {
        pt: ['Enviando sua solicitação…', 'Não foi possível confirmar o envio. Seus dados foram preservados. Tente novamente.', 'Conclua a verificação de segurança antes de enviar.'],
        en: ['Sending your request…', 'We could not confirm submission. Your entries have been preserved. Please try again.', 'Complete the security verification before submitting.'],
        es: ['Enviando su solicitud…', 'No se pudo confirmar el envío. Sus datos se han conservado. Inténtelo de nuevo.', 'Complete la verificación de seguridad antes de enviar.'],
        it: ['Invio della richiesta…', 'Non è stato possibile confermare l’invio. I dati sono stati conservati. Riprovi.', 'Completi la verifica di sicurezza prima di inviare.'],
        fr: ['Envoi de votre demande…', 'L’envoi n’a pas pu être confirmé. Vos données ont été conservées. Veuillez réessayer.', 'Terminez la vérification de sécurité avant l’envoi.'],
        de: ['Ihre Anfrage wird gesendet…', 'Der Versand konnte nicht bestätigt werden. Ihre Eingaben wurden beibehalten. Bitte versuchen Sie es erneut.', 'Schließen Sie vor dem Senden die Sicherheitsprüfung ab.']
    };
    const active = new WeakSet();

    function language(form) {
        const field = form.elements.namedItem('lang');
        const lang = (field && field.value || document.documentElement.lang || 'pt').toLowerCase().split('-')[0];
        return Object.prototype.hasOwnProperty.call(messages, lang) ? lang : 'pt';
    }

    function statusRegion(form) {
        let region = form.querySelector('[data-rmb-form-status]');
        if (!region) {
            region = document.createElement('p');
            region.setAttribute('data-rmb-form-status', '');
            form.append(region);
        }
        region.setAttribute('role', 'status');
        region.setAttribute('aria-live', 'polite');
        region.setAttribute('aria-atomic', 'true');
        return region;
    }

    function show(region, state, text) {
        region.dataset.state = state;
        region.textContent = text;
    }

    function resetCaptcha(form) {
        const widget = form.querySelector('.cf-turnstile');
        if (!widget || !window.turnstile) return;
        try {
            window.turnstile.reset(widget.dataset.turnstileWidgetId || (widget.id ? '#' + CSS.escape(widget.id) : widget));
        } catch (_) {
            // The widget may already have been removed or expired.
        }
    }

    document.addEventListener('submit', async (event) => {
        const form = event.target;
        if (!(form instanceof HTMLFormElement) || !form.matches('[data-rmb-form]')) return;
        if (event.defaultPrevented || form.method.toLowerCase() !== 'post') return;
        event.preventDefault();
        if (active.has(form)) return;

        const [sending, networkError, captchaRequired] = messages[language(form)];
        const region = statusRegion(form);
        const data = new FormData(form);
        const submitter = event.submitter;
        if (submitter && submitter.name && !submitter.disabled) {
            data.append(submitter.name, submitter.value);
        }
        if (form.querySelector('.cf-turnstile') && !data.get('cf-turnstile-response')) {
            show(region, 'error', captchaRequired);
            return;
        }

        const buttons = Array.from(form.elements).filter(element =>
            (element instanceof HTMLButtonElement && element.type === 'submit') ||
            (element instanceof HTMLInputElement && ['submit', 'image'].includes(element.type))
        ).filter(element => !element.disabled);
        active.add(form);
        buttons.forEach(button => { button.disabled = true; });
        form.setAttribute('aria-busy', 'true');
        show(region, 'sending', sending);

        const controller = new AbortController();
        const timer = window.setTimeout(() => controller.abort(), 45000);
        try {
            const response = await fetch(form.action, {
                method: 'POST',
                body: data,
                headers: { Accept: 'application/json' },
                credentials: 'omit',
                redirect: 'error',
                signal: controller.signal
            });
            const result = await response.json();
            if (!result || typeof result.success !== 'boolean' || typeof result.message !== 'string') {
                throw new Error('Invalid response');
            }
            if (response.ok && result.success) {
                form.reset();
                show(region, 'success', result.message);
            } else {
                show(region, 'error', result.message);
            }
        } catch (_) {
            show(region, 'error', networkError);
        } finally {
            window.clearTimeout(timer);
            resetCaptcha(form);
            form.removeAttribute('aria-busy');
            buttons.forEach(button => { button.disabled = false; });
            active.delete(form);
        }
    });
})();
