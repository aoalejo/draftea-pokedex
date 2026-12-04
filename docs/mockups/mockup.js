// Arma listas de ejemplo para los mockups a partir de atributos data-*.
// Uso: <div data-list="rows|cards-row|grid|skeleton" data-from="1" data-count="10" data-hover="2"></div>
const NAMES = [
  'bulbasaur', 'ivysaur', 'venusaur', 'charmander', 'charmeleon', 'charizard',
  'squirtle', 'wartortle', 'blastoise', 'caterpie', 'metapod', 'butterfree',
  'weedle', 'kakuna', 'beedrill', 'pidgey', 'pidgeotto', 'pidgeot',
  'rattata', 'raticate', 'spearow', 'fearow', 'ekans', 'arbok',
  'pikachu', 'raichu', 'sandshrew', 'sandslash', 'nidoran-f', 'nidorina',
];
const label = (slug) => slug.split('-').map((w) => w[0].toUpperCase() + w.slice(1)).join(' ');
const num = (n) => '#' + String(n).padStart(3, '0');
const sprite = (n) => `https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/${n}.png`;

document.querySelectorAll('[data-list]').forEach((el) => {
  const kind = el.dataset.list;
  const from = Number(el.dataset.from || 1);
  const count = Number(el.dataset.count || 10);
  const hover = Number(el.dataset.hover || 0);
  let html = '';
  for (let n = from; n < from + count; n++) {
    const name = label(NAMES[(n - 1) % NAMES.length]);
    if (kind === 'rows') {
      html += `<div class="row"><img src="${sprite(n)}" alt=""><div><div class="name">${name}</div><div class="num">${num(n)}</div></div></div>`;
    } else if (kind === 'cards-row') {
      html += `<div class="crow"><img src="${sprite(n)}" alt=""><div><div class="num">${num(n)}</div><div class="name">${name}</div></div></div>`;
    } else if (kind === 'grid') {
      html += `<div class="card${n === hover ? ' hover' : ''}"><img src="${sprite(n)}" alt=""><div class="num">${num(n)}</div><div class="name">${name}</div></div>`;
    } else if (kind === 'skeleton') {
      html += '<div class="row"><div class="sk" style="width:56px;height:56px;border-radius:50%"></div>'
        + '<div style="flex:1"><div class="sk" style="width:45%;height:14px;margin-bottom:8px"></div>'
        + '<div class="sk" style="width:20%;height:12px"></div></div></div>';
    }
  }
  el.innerHTML = html;
});
