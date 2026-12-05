---
layout: default
title: about
permalink: /about/
lang: en
---

<div class="profile-block">
  <img src="{{ 'https://avatars.githubusercontent.com/u/69150061?v=4' | relative_url }}" alt="mitsuakki" class="profile-avatar">
  <div class="profile-text">
    <h1>Alexis M. Daugé <span style="color: var(--fg-muted); font-size: 0.85rem; font-weight: 400;">@mitsuakki</span></h1>
    <p>Software &amp; reverse engineer. Cognitive science student at <a href="https://ensc.bordeaux-inp.fr/">ENSC Bordeaux INP</a>.</p>
  </div>
</div>

{% assign pins = site.data.pinned_repos %}
{% if pins and pins.size > 0 %}
## Pinned projects

<dl>
  {% for repo in pins %}
  <dt><a href="{{ repo.url | escape }}">{{ repo.name | escape }}</a></dt>
  {% if repo.description %}
  <dd>{{ repo.description | escape }}</dd>
  {% endif %}
  {% endfor %}
</dl>

{% endif %} 

## tools

<table>
  <thead><tr><th>category</th><th>stack</th></tr></thead>
  <tbody>
    <tr>
      <td>RE platforms</td>
      <td><code>Binary Ninja</code> <code>Ghidra</code> <code>radare2</code> <code>x64dbg</code></td>
    </tr>
    <tr>
      <td>dynamic analysis</td>
      <td><code>Frida</code> <code>angr</code></td>
    </tr>
    <tr>
      <td>languages</td>
      <td><code>C++</code> <code>Python</code> <code>Go</code> <code>Java</code> <code>PHP</code> <code>V</code> <code>NASM</code></td>
    </tr>
    <tr>
      <td>infra &amp; tooling</td>
      <td><code>Docker</code> <code>CMake</code> <code>MCP</code> <code>QEMU</code></td>
    </tr>
  </tbody>
</table>

## currently

Learning how CPUs work from the metal up. Building an x86_64 kernel without looking at Linux source first. Getting better at reading disassembly faster than the obfuscator can hide it.

Always looking for the next hard problem.

- GitHub: [mitsuakki](https://github.com/mitsuakki)
- LinkedIn: [alexis-dauge](https://linkedin.com/in/alexis-dauge)
