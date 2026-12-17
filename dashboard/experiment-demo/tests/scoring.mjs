// Checks js/ui/scoring.js against the study's own published scores.
// Usage: node tests/scoring.mjs <folder "data_cognitive_tasks" of the study>
// Reads every raw session file, scores it with our code, and compares with
// convenience_datasets/summary_scores_all_tasks_by_session.csv. Prints totals only.
import fs from 'node:fs'; import path from 'node:path';
import {SCORERS, framing} from '../js/ui/scoring.js';
const DIR=process.argv[2]; if(!DIR){console.log('Give the folder data_cognitive_tasks');process.exit(2)}
function csv(text){const rows=[];let row=[],cell='',quoted=false;text=text.replace(/^\uFEFF/,'');
  for(let i=0;i<text.length;i++){const c=text[i];if(quoted){if(c==='"'){if(text[i+1]==='"'){cell+='"';i++}else quoted=false}else cell+=c}else if(c==='"')quoted=true;else if(c===','){row.push(cell);cell=''}else if(c==='\n'){row.push(cell.replace(/\r$/,''));rows.push(row);row=[];cell=''}else cell+=c}
  if(cell||row.length){row.push(cell);rows.push(row)}const head=rows.shift();return rows.map(r=>Object.fromEntries(head.map((h,i)=>[h,r[i]])))}
// The raw files hold Python text: {'Q1': '35'}, ['red'], None, True.
const python=t=>{try{return JSON.parse(t.replace(/\\'/g,'’').replace(/'/g,'"').replace(/\bNone\b(?!")/g,'null').replace(/\bnan\b/g,'null'))}catch{return t}};
const NUM=/^(points_won|option[AB]_reward|left_lottery_gold_prop|right_lottery_gold_prop|unique_trial|chart_height|response_slider|correct_answer|response_choice)$/;
const clean=r=>{const o={};for(const[k,v]of Object.entries(r)){if(v===''||v==='NA'||v==='None')o[k]=null;else if(v==='True')o[k]=true;else if(v==='False')o[k]=false;else if(/^[[{]/.test(v))o[k]=python(v);else if(NUM.test(k))o[k]=Number(v);else o[k]=v}return o};
const TASK={crt_correct_mean:'cognitive_reflection',number_series_correct_mean:'number_series',gl_correct_mean:'graph_literacy',raven_correct_mean:'raven_matrix',impossible_question_GK_mean_correct:'impossible_question',impossible_question_IQ_mean_correct:'impossible_question',impossible_question_GK_calibration:'impossible_question',time_series_mse_mean:'time_series',bayesian_update_easy_mean:'bayesian_update_easy',bayesian_update_hard_mean:'bayesian_update_hard',dn_version_A_correct_mean:'denominator_neglect_version_A',dn_version_B_correct_mean:'denominator_neglect_version_B',leapfrog_optimal_choice_mean:'leapfrog',cfs_score_mean:'coherence_forecasting'};
const expected=csv(fs.readFileSync(path.join(DIR,'convenience_datasets/summary_scores_all_tasks_by_session.csv'),'utf8'));
const tally={},miss={},add=(k,ours,theirs,id)=>{const t=tally[k]??={same:0,different:0};const a=theirs==='NA'||theirs===undefined||theirs==='NaN'?null:Number(theirs);if(a===null)return;if(ours!==null&&ours!==undefined&&Math.abs(ours-a)<1e-6)t.same++;else{t.different++;(miss[k]??=[]).push([id,ours,a])}};
const people={};
for(const row of expected){const f=path.join(DIR,'raw_session_data',row.session_id+'.csv');if(!fs.existsSync(f))continue;
  const trials=csv(fs.readFileSync(f,'utf8')).map(clean);
  for(const[column,task]of Object.entries(TASK)){if(row[column]==='NA')continue;let r;try{r=SCORERS[task](trials,null).study[column]}catch(e){r='error '+e.message}add(column,typeof r==='string'?null:r,row[column],row.session_id)}
  (people[row.subject_id]??={row,trials:[]}).trials.push(...trials.filter(t=>t.admc_id));}
// These three are scored per person, across both sessions.
for(const[id,{row,trials}]of Object.entries(people)){add('resistance_to_framing_score_mean',framing(trials,null,['rc','a']).study.resistance_to_framing_score_mean,row.resistance_to_framing_score_mean,id);add('risk_perception_prop_consistent',SCORERS.admc_rp(trials).study.risk_perception_prop_consistent,row.risk_perception_prop_consistent,id);add('dr_score_mean',SCORERS.admc_dr(trials,null).study.dr_score_mean,row.dr_score_mean,id)}
let same=0,different=0;for(const[k,t]of Object.entries(tally)){same+=t.same;different+=t.different;console.log(`${k}: ${t.same} of ${t.same+t.different} identical`);if(process.env.DETAIL&&miss[k])console.log('   ',JSON.stringify(miss[k].slice(0,6)))}
console.log(`\n${same} of ${same+different} published scores reproduced`);
