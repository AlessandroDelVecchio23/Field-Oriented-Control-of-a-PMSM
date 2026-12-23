%  INIT_PMSM  -  Inizializzazione azionamento PMSM isotropo (FOC/AC)
clear; clc;

%% ---- 1) DATI DI TARGA
Pn   = 80e3;      % [W]   potenza nominale (albero)
Vn   = 210;       % [V]   tensione nominale CONCATENATA (rms)  <-- ipotesi
Vs=Vn/sqrt(3);    % [V]   tensione di fase
V_pk=Vs*sqrt(2);  % [V]   tensione di picco
fn   = 250;       % [Hz]  frequenza elettrica nominale
p    = 3;         % [-]   coppie polari
J    = 0.3;       % [kgm2] inerzia
Vdc  = 350;       % [V]   tensione DC-link inverter

%% ---- 2) IPOTESI REALISTICHE 
eta   = 0.95;     % [-] rendimento nominale
cosfi = 0.80;     % [-] fattore di potenza nominale
Ts    = 1e-4;     % [s] periodo di campionamento/PWM (10 kHz)

%% ---- 3) GRANDEZZE BASE 
we_n    = 2*pi*fn;         % [rad/s] pulsazione elettrica nominale
w_r_n   = we_n/p;          % [rad/s] velocita' meccanica nominale
nrpm    = w_r_n*60/(2*pi); % [rpm]
w_r_max = 2*w_r_n;         % [rad/s] velocita' massima (2x)
T_n     = Pn/w_r_n;        % [Nm]    coppia nominale (albero)

%% ---- 4) CORRENTE NOMINALE
P_in  = Pn/eta;              % [W]   potenza elettrica assorbita
I_s   = P_in/(3*Vs*cosfi);   % [A]   corrente di linea nominale (rms)
I_pk  = sqrt(2)*I_s;         % [A]   picco di fase  (= iq nom, id=0)

%% ---- 5) PARAMETRI DI MACCHINA
% MTPA su macchina isotropa  ->  id = 0  ->  T = 3/2 * p * lambda_m * iq
% Nel traccia: in condizioni nominali la macchina lavora con il MTPA
phi = T_n/(1.5*p*I_pk);   % [Wb]  flusso magneti permanenti

% Perdite Joule = uniche perdite  ->  Pcu = Pin - Pn = 3*Rs*In^2
Pcu = P_in - Pn;                       % [W] perdite Joule
Rs  = Pcu/(3*I_s^2);                  % [Ohm] resistenza di statore
tau=1/300;
% Induttanza di statore
L=sqrt((V_pk^2-(Rs*I_pk+p*w_r_n*phi)^2)/(p*w_r_n*I_pk)^2);  % [H] 
%L=sqrt(VLIM^2/(p*w_r_n*I_LIM)^2 - (phi/I_LIM)^2);

%% ---- Controllore di velocità
KP_WR=T_n/(0.05*w_r_n);
KI_WR=0.5*KP_WR^2/J;
% KI_WR=1/10*KP_WR^2/J;

%% ---- Controllore di corrente
KP_I=1/2*L/Ts;
KI_I=0.05*KP_I^2/L;

KP_I_q=KP_I;
KI_I_q=KI_I;

KP_I_d=KP_I;
KI_I_d=KI_I;


%% ---- 6) LIMITI 
I_LIM  = I_pk;             % [A] limite di corrente (picco). Alza per overload.
Ich   = phi/L;             % [A] corrente caratteristica (deflussaggio ideale)
T_LIM = 1.5*p*phi*I_LIM;   % [Nm] limite di coppia ----- PER COME ABBIAMO FATTO -> Coppia nominale = Coppia limite
VLIM  = KP_I*I_pk/sqrt(3);       % [V] max picco di fase con iniezione min/max (SVPWM)

% Velocità di base
%W_RA = w_r_n;
W_RA = VLIM/(p*sqrt(phi^2 + (L*I_LIM)^2)); % [rad/s] Velocità di inizio del deflussaggio

%KP_I_q=1/3*L/Ts;
%KI_I_q=1/10*KP_I_q^2/L;
%KP_I_d=KP_I_q;
%KI_I_d=KI_I_q;

%% ---- 7) LEGGE DI CARICO   T_load = k*wm^3  (Pn a 2*wmn) -----------------
kload = Pn/(2*w_r_n)^4;     % [Nm/(rad/s)^3]  P = k*wm^4  ->  P(2wmn)=Pn
Tload_n  = kload * (w_r_n^3);   % [Nm] Coppia di carico alla velocita' nominale [Nm]
Tload_2x = kload * (w_r_max^3); % [Nm] Coppia di carico alla velocita' massima  [Nm]

%% ---- 9) RIEPILOGO ------------------------------------------------------
% fprintf('\n===== PARAMETRI PMSM =====\n');
% fprintf(' n nom          : %6.0f rpm  (wmn=%.1f rad/s, wmax=%.1f)\n',nrpm,w_r_n,w_r_max);
% fprintf(' Coppia nom Tn  : %6.1f Nm\n',T_n);
% fprintf(' Corrente In    : %6.1f A rms   (picco %.1f A)\n',I_s,I_pk);
% fprintf(' lambda_m       : %6.4f Wb\n',phi);
% fprintf(' Rs             : %6.4f Ohm\n',Rs);
% fprintf(' Ls = Ld = Lq   : %6.3f mH     (tau_e=%.2f ms)\n',L*1e3,tau_e*1e3);
% fprintf(' Ich=lam/Ls     : %6.0f A       (Ipk=%.0f A)\n',Ich,I_pk);
% fprintf(' T_LIM          : %6.1f Nm\n',T_LIM);
% fprintf(' VLIM (picco)   : %6.1f V\n',VLIM);
% fprintf(' Carico k       : %.3e Nm/(rad/s)^3   Tload(2x)=%.1f Nm\n',kload,Tload_2x);
% fprintf(' Velocità di inizio del deflussaggio W_RA = %.2f rad/s (elettrica)\n',W_RA);

% verifica tensione nominale
% v_q = Rs*I_pk + we_n*phi;
% v_d = -we_n*L*I_pk;
% Vhat = hypot(v_d,v_q);
% fprintf(' Verifica V nom : %6.1f V  (atteso sqrt(2)*Vn/sqrt(3)=%.1f)\n',Vhat,sqrt(2)*Vn/sqrt(3));
% fprintf('================================\n\n');