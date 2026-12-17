import { createRoot } from 'react-dom/client';
import './styles.css';
import './motion.css';
import { app } from './data/store';
import { startAccount } from './logic/account';
import { startCatalog } from './logic/catalog';
import { startEngine } from './logic/flow';
import { focus } from './logic/focus';
import { startRipples } from './logic/ripple';
import { App } from './ui/App';

void startCatalog();
app.load();
focus.load();
createRoot(document.getElementById('root')!).render(<App />);
startAccount();
startEngine();
startRipples();
