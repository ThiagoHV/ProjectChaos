type ObjectValue = Record<string, unknown>;
const object = (v: unknown): v is ObjectValue => !!v && typeof v === 'object' && !Array.isArray(v);
const number = (v: unknown) => typeof v === 'number' && Number.isFinite(v) && v >= 0 && v <= Number.MAX_SAFE_INTEGER;
const arrays = ['cores','weapons','passives','upgrades','achievements'];
const stats = ['attempts','wins','losses','time','shots','hits','damage','parries','dodges','ruptures','dashes'];
// Reject dangerous keys and excessive nesting before data reaches the engine.
export function validTree(value: unknown, depth = 0, budget = {left:50000}): boolean {
  if (--budget.left < 0 || depth > 16) return false;
  if (typeof value === 'number') return Number.isFinite(value) && Math.abs(value) <= Number.MAX_SAFE_INTEGER;
  if (typeof value === 'string') return value.length <= 8192;
  if (!value || typeof value !== 'object') return true;
  if (Array.isArray(value) && value.length > 2000) return false;
  return Object.entries(value).every(([key,item]) => !['__proto__','constructor','prototype'].includes(key) && key.length <= 128 && validTree(item,depth+1,budget));
}
export function validPayload(p: unknown): p is ObjectValue {
  if (!object(p) || !Object.keys(p).length || Object.keys(p).some(k=>!['settings','campaigns'].includes(k)) || !validTree(p)) return false;
  if (p.settings !== undefined && !object(p.settings)) return false;
  if (p.campaigns === undefined) return true;
  const c=p.campaigns;
  if (!object(c) || !Array.isArray(c.slots) || c.slots.length !== 3 || !Number.isInteger(c.active) || Number(c.active)<0 || Number(c.active)>2) return false;
  return c.slots.every(s=>{
    if (!object(s)) return false;
    if (!Object.keys(s).length) return true;
    if (arrays.some(k=>!Array.isArray(s[k])) || !object(s.stats) || !object(s.records)) return false;
    const values=s.stats;
    if (stats.some(k=>!number(values[k]))) return false;
    if (['unlocked','weapon','special','fragments','difficulty','infinite'].some(k=>!number(s[k]))) return false;
    if (Number(s.difficulty)>5 || Number(s.unlocked)>11 || Number(s.weapon)>11 || Number(s.special)>7) return false;
    return (s.cores as unknown[]).every(v=>Number.isInteger(v)&&Number(v)>=0&&Number(v)<=11);
  });
}
