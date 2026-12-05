'use strict';
const menu = document.querySelector('.menu-button');
menu?.addEventListener('click', () => {
  const open = document.body.classList.toggle('nav-open');
  menu.setAttribute('aria-expanded', String(open));
});
document.addEventListener('keydown', event => {
  if (event.key === 'Escape') { document.body.classList.remove('nav-open'); menu?.setAttribute('aria-expanded', 'false'); }
});
for (const form of document.querySelectorAll('.delete-form')) form.addEventListener('submit', event => {
  if (!confirm('Delete this transaction? This cannot be undone.')) event.preventDefault();
});
const editor = document.querySelector('#transaction-form');
if (editor) {
  const format = value => (value / 100).toLocaleString('en', {minimumFractionDigits: 2, maximumFractionDigits: 2});
  const preview = () => {
    const value = editor.elements.amount.value;
    const parts = value.split('.');
    const cents = /^\d{1,9}(\.\d{1,2})?$/.test(value) ? Number(parts[0]) * 100 + Number(((parts[1] || '') + '00').slice(0, 2)) : 0;
    const income = editor.elements.type.value === 'income';
    const moneyCents = input => {
      const value = input || '0';
      if (!/^\d{1,9}(\.\d{1,2})?$/.test(value)) return 0;
      const pieces = value.split('.');
      return Number(pieces[0]) * 100 + Number(((pieces[1] || '') + '00').slice(0, 2));
    };
    const gst = income ? Math.floor((cents + 5) / 10) : moneyCents(editor.elements.expenseGst.value);
    const percent = moneyCents(editor.elements.claimablePercent.value);
    const credit = income ? 0 : Math.floor((gst * Math.min(10000, percent) + 5000) / 10000);
    document.querySelector('#expense-gst-fields').hidden = income;
    editor.elements.expenseGst.disabled = income;
    editor.elements.claimablePercent.disabled = income;
    editor.elements.expenseGst.required = !income;
    document.querySelector('#preview-gst-label').textContent = income ? 'GST collected (10%)' : 'GST paid';
    document.querySelector('#preview-credit-row').hidden = income;
    document.querySelector('#preview-credit').textContent = format(credit);
    document.querySelector('#preview-amount').textContent = format(cents);
    document.querySelector('#preview-gst').textContent = format(gst);
    document.querySelector('#preview-total').textContent = format(cents + gst);
    document.querySelector('#preview-total-label').textContent = income ? 'Total received' : 'Total expense';
    document.querySelector('#gst-help').textContent = income ? '10% GST is added to this income. The GST amount is kept separate from your net balance.' : 'Enter GST from your receipt and the eligible claimable percentage. Expense GST is never inferred automatically.';
  };
  editor.addEventListener('input', preview);
  preview();
}

for (const form of document.querySelectorAll('.category-delete-form')) form.addEventListener('submit', event => {
  if (!confirm('Delete this unused category? This cannot be undone.')) event.preventDefault();
});

const periodForm = document.querySelector('#period-form');
if (periodForm) {
  const refreshPeriod = () => {
    const mode = periodForm.elements.period.value;
    periodForm.querySelector('[data-period-month]').hidden = mode !== 'monthly';
    periodForm.querySelector('[data-period-fy]').hidden = mode === 'monthly';
    periodForm.querySelector('[data-period-quarter]').hidden = mode !== 'quarterly';
  };
  periodForm.elements.period.addEventListener('change', refreshPeriod);
  refreshPeriod();
}
