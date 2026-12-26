%% =====================================================================
%  YUKSEK DOGRULUKLU (HIGH-FIDELITY) 1-DOF DIKEY ROKET UCUS SIMULASYONU
%  ---------------------------------------------------------------------
%  Kalkis yeri     : Ankara (rakim 900 m, MSL)
%  Kutle           : m0 = 20 kg (kalkis), m_dry = 8 kg (yakitsiz)
%  Yanma suresi    : 4.5 s, yakit dogrusal azalir
%  Referans Cd     : 0.2 (subsonik), transonik sok dalgasi sicramasi
%                    (M=0.8-1.2) ve hipersonik asimptot dahil
%  Yontem          : 4. mertebe Runge-Kutta (RK4), dt = 0.001 s
%
%  ONEMLI VARSAYIM:
%  "Vakumdaki delta-v" (2246.4356 m/s), Tsiolkovsky roket denklemi ile
%  YERCEKIMI VE SURUKLENME KAYBI OLMADAN elde edilecek ideal hizdir:
%       dv_vacuum = ve * ln(m0/m_dry)
%  Bu degerden motorun EFEKTIF EGZOZ HIZI (ve) geri hesaplanir ve sabit
%  bir itki kuvveti olarak yanma suresi boyunca uygulanir. Roket rampada
%  v=0 hizindan kalkar; gercek burnout hizi, yercekimi kaybi (gravity
%  loss) ve atmosferik surtunme kaybi (drag loss) nedeniyle 2246.4356
%  m/s'nin ALTINDA cikacaktir. Bu, istenen "gercekci" sonuctur.
% =====================================================================

clear; clc; close all;

%% 1. GIRIS PARAMETRELERI ------------------------------------------------
z0_launch   = 900;              % Ankara rakimi [m, MSL]
m0          = 20;                % Kalkis toplam kutlesi [kg]
m_dry       = 8;                 % Yakitsiz kuru kutle [kg]
m_prop      = m0 - m_dry;        % Yakit kutlesi [kg] (=12 kg)
t_burn      = 4.5;                % Motor yanma suresi [s]
dv_vacuum   = 2246.4356;          % Vakumdaki teorik (ideal) delta-v [m/s]
D           = 0.10;               % Roket govde capi [m]
A           = pi/4 * D^2;         % On yuzey (referans) alani [m^2]
g0          = 9.80665;            % Deniz seviyesi yercekimi ivmesi [m/s^2]
RE          = 6371000;            % Dunya ortalama yaricapi [m]
Cd_ref      = 0.20;               % Referans (subsonik) surukleme katsayisi

dt          = 0.001;              % Zaman adimi [s] - yuksek hassasiyet
t_max_safety = 500;                % Guvenlik siniri [s] (surukleme olmasa
                                    % bile v/g_ort ~ 2246/9.5 =~ 236 s
                                    % civarinda apogeeye ulasilir; pay
                                    % birakildi)

%% 2. MOTOR / ITKI MODELI --------------------------------------------------
% dv_vacuum = ve * ln(m0/m_dry)  ->  ve (efektif egzoz hizi) geri cozulur
ve      = dv_vacuum / log(m0/m_dry);     % Efektif egzoz hizi [m/s]
mdot    = m_prop / t_burn;                 % Kutle akis hizi [kg/s]
Thrust  = ve * mdot;                        % Sabit itki kuvveti (yanma boyunca) [N]

fprintf('=========================================================\n');
fprintf(' MOTOR PARAMETRELERI (Tsiolkovsky denkleminden geri cozum)\n');
fprintf('=========================================================\n');
fprintf('Efektif egzoz hizi (ve)  : %8.2f m/s\n', ve);
fprintf('Kutle akis hizi (mdot)   : %8.4f kg/s\n', mdot);
fprintf('Sabit itki kuvveti (F)   : %8.2f N\n', Thrust);
fprintf('Kalkis T/W orani         : %8.2f\n\n', Thrust/(m0*g0));

%% 3. ATMOSFER MODELI KONTROLU --------------------------------------------
useToolbox = (exist('atmosisa','file') == 2);
if useToolbox
    fprintf('Atmosfer modeli: MATLAB Aerospace Toolbox -> atmosisa()\n\n');
else
    warning(['Aerospace Toolbox / atmosisa() bulunamadi. ', ...
             'Dahili yaklasik ISA (1976) modeli kullanilacak.']);
end

%% 4. PARAMETRE PAKETI (fonksiyonlara gecirmek icin) ----------------------
params = struct( ...
    'z0_launch', z0_launch, 'm0', m0, 'm_dry', m_dry, 'mdot', mdot, ...
    'Thrust', Thrust, 't_burn', t_burn, 'g0', g0, 'RE', RE, ...
    'A', A, 'Cd_ref', Cd_ref, 'useToolbox', useToolbox);

%% 5. RK4 ILE SAYISAL ENTEGRASYON -----------------------------------------
nMax = ceil(t_max_safety/dt) + 2;

t_arr  = zeros(nMax,1);
z_arr  = zeros(nMax,1);   % kalkis noktasina gore net irtifa (agl)
v_arr  = zeros(nMax,1);
Cd_arr = zeros(nMax,1);
Fd_arr = zeros(nMax,1);
M_arr  = zeros(nMax,1);

y  = [0; 0];   % [z (agl); v]
t  = 0;
i  = 1;

[Cd_arr(1), Fd_arr(1), M_arr(1)] = instantaneousDragInfo(t, y, params);
t_arr(1) = 0; z_arr(1) = 0; v_arr(1) = 0;

apogee_reached = false;
t_apogee = NaN; z_apogee = NaN;

while ~apogee_reached && i < nMax
    k1 = rocketDynamics(t,          y,             params);
    k2 = rocketDynamics(t + dt/2,   y + dt/2*k1,   params);
    k3 = rocketDynamics(t + dt/2,   y + dt/2*k2,   params);
    k4 = rocketDynamics(t + dt,     y + dt*k3,     params);

    y_new = y + (dt/6)*(k1 + 2*k2 + 2*k3 + k4);
    t_new = t + dt;

    % Apogee tespiti: hiz pozitiften negatife/sifira gectigi an
    % (yanma bitmis olmali, yoksa itki asamasinda gecici salinim olabilir)
    if t > t_burn && y(2) > 0 && y_new(2) <= 0
        frac     = y(2) / (y(2) - y_new(2));   % lineer interpolasyon
        t_apogee = t + frac*dt;
        z_apogee = y(1) + frac*(y_new(1) - y(1));
        apogee_reached = true;
    end

    i = i + 1;
    t = t_new;
    y = y_new;

    t_arr(i) = t;
    z_arr(i) = y(1);
    v_arr(i) = y(2);
    [Cd_arr(i), Fd_arr(i), M_arr(i)] = instantaneousDragInfo(t, y, params);
end

% Dizileri gercek kullanilan uzunluga kirp
t_arr  = t_arr(1:i);
z_arr  = z_arr(1:i);
v_arr  = v_arr(1:i);
Cd_arr = Cd_arr(1:i);
Fd_arr = Fd_arr(1:i);
M_arr  = M_arr(1:i);

if ~apogee_reached
    warning('Guvenlik zaman siniri (%d s) icinde apogee tespit edilemedi.', t_max_safety);
    [~, idxMax] = max(z_arr);
    t_apogee = t_arr(idxMax);
    z_apogee = z_arr(idxMax);
end

%% 6. SONUCLARIN RAPORLANMASI ----------------------------------------------
[~, idxMaxM]  = max(M_arr);
[~, idxMaxFd] = max(abs(Fd_arr));
v_burnout_idx = find(t_arr >= t_burn, 1, 'first');

fprintf('=========================================================\n');
fprintf(' UCUS SONUCLARI\n');
fprintf('=========================================================\n');
fprintf('Yanma sonu (burnout) hizi        : %8.2f m/s  (t=%.3f s, dv_vacuum=%.2f m/s idi)\n', ...
        v_arr(v_burnout_idx), t_arr(v_burnout_idx), dv_vacuum);
fprintf('Maksimum Mach sayisi              : %8.3f  (t=%.3f s)\n', M_arr(idxMaxM), t_arr(idxMaxM));
fprintf('Maksimum surukleme kuvveti        : %8.2f N  (t=%.3f s)\n', abs(Fd_arr(idxMaxFd)), t_arr(idxMaxFd));
fprintf('---------------------------------------------------------\n');
fprintf('MAKSIMUM NET IRTIFA (APOGEE)      : %8.2f m  (kalkis noktasina gore)\n', z_apogee);
fprintf('APOGEE - DENIZ SEVIYESINDEN (MSL) : %8.2f m\n', z_apogee + z0_launch);
fprintf('TEPE NOKTASINA ULASMA SURESI      : %8.3f s\n', t_apogee);
fprintf('=========================================================\n');

%% 7. GRAFIKLER -------------------------------------------------------------
figure('Name','Roket 1-DOF Ucus Simulasyonu','Color','w','Position',[80 80 1100 780]);

subplot(2,2,1);
plot(t_arr, z_arr, 'b-', 'LineWidth', 1.6); hold on;
plot(t_apogee, z_apogee, 'ro', 'MarkerFaceColor','r','MarkerSize',7);
xline(t_burn, 'k--', 'Yanma bitisi');
xlabel('Zaman (s)'); ylabel('Net Irtifa (m)');
title(sprintf('Zaman - Irtifa (Apogee = %.1f m @ t=%.2f s)', z_apogee, t_apogee));
grid on; box on;

subplot(2,2,2);
yyaxis left
plot(t_arr, v_arr, 'b-', 'LineWidth', 1.4);
ylabel('Hiz (m/s)');
yyaxis right
plot(t_arr, M_arr, 'r-', 'LineWidth', 1.2);
ylabel('Mach Sayisi');
xline(t_burn, 'k--');
xlabel('Zaman (s)');
title('Zaman - Hiz ve Mach Sayisi');
grid on; box on;

subplot(2,2,3);
plot(t_arr, Cd_arr, 'm-', 'LineWidth', 1.6); hold on;
xline(t_burn, 'k--');
xlabel('Zaman (s)'); ylabel('C_d (surukleme katsayisi)');
title('Zaman - Dinamik Surukleme Katsayisi (C_d)');
grid on; box on;

subplot(2,2,4);
plot(t_arr, Fd_arr, 'Color',[0.85 0.33 0.10], 'LineWidth', 1.6); hold on;
xline(t_burn, 'k--');
xlabel('Zaman (s)'); ylabel('Surukleme Kuvveti (N)');
title('Zaman - Surtunme (Surukleme) Kuvveti');
grid on; box on;

sgtitle('Ankara''dan Dikey Firlatilan Roket - 1-DOF Yuksek Dogruluklu Ucus Simulasyonu');

%% =========================================================================
%                          YEREL FONKSIYONLAR (LOCAL FUNCTIONS)
%  =========================================================================

function dydt = rocketDynamics(t, y, p)
% ROCKETDYNAMICS  Roketin 1-DOF hareket denklemlerini dondurur.
%   y(1) = z  : kalkis noktasina gore irtifa [m]
%   y(2) = v  : dikey hiz [m/s]  (yukari pozitif)

    z = y(1);
    v = y(2);
    z_abs = max(p.z0_launch + z, 0);   % MSL irtifasi (atmosfer/g icin)

    % --- Kutle ve itki (dogrusal yakit azalimi) ---
    if t <= p.t_burn
        m        = p.m0 - p.mdot*t;
        F_thrust = p.Thrust;
    else
        m        = p.m_dry;
        F_thrust = 0;
    end

    % --- Degisken yercekimi (ters kare kanunu) ---
    g = p.g0 * (p.RE / (p.RE + z_abs))^2;

    % --- Atmosfer (yogunluk, ses hizi) ---
    [rho, a_sound] = getAtmosphere(z_abs, p.useToolbox);

    % --- Mach sayisi ve dinamik Cd ---
    Mach = abs(v) / a_sound;
    Cd   = dragCoefficient(Mach, p.Cd_ref);

    % --- Surukleme kuvveti (harekete zit yonde) ---
    Fd = 0.5 * rho * v^2 * Cd * p.A * sign(v);

    % --- Newton'un 2. kanunu ---
    dvdt = (F_thrust - m*g - Fd) / m;
    dzdt = v;

    dydt = [dzdt; dvdt];
end


function [Cd, Fd, Mach] = instantaneousDragInfo(t, y, p)
% INSTANTANEOUSDRAGINFO  Grafik/log icin anlik Cd, Fd, Mach hesaplar.
    z = y(1); v = y(2);
    z_abs = max(p.z0_launch + z, 0);
    [rho, a_sound] = getAtmosphere(z_abs, p.useToolbox);
    Mach = abs(v) / a_sound;
    Cd   = dragCoefficient(Mach, p.Cd_ref);
    Fd   = 0.5 * rho * v^2 * Cd * p.A * sign(v);
end


function [rho, a_sound, P, T] = getAtmosphere(h_msl, useToolbox)
% GETATMOSPHERE  Deniz seviyesinden itibaren (MSL) irtifaya gore
% yogunluk, ses hizi, basinc ve sicaklik dondurur.
%   h_msl : Deniz seviyesinden geometrik irtifa [m]
%
%   atmosisa() gecerlilik siniri: -5000 m ... 84852 m (mezopoz).
%   Bu sinirin uzerinde 'action','none' ile son gecerli deger sabit
%   tutulur (MATLAB'in extended davranisi); performans icin uyarilar
%   bastirilir.

    if useToolbox
        try
            [T, a_sound, P, rho] = atmosisa(h_msl, 'action', 'none');
        catch
            % Eski MATLAB surumlerinde 'action' name-value desteklenmeyebilir
            h_clamped = min(max(h_msl, -5000), 84852);
            [T, a_sound, P, rho] = atmosisa(h_clamped);
        end
    else
        [T, a_sound, P, rho] = manualISA(h_msl);
    end
end


function [T, a_sound, P, rho] = manualISA(h)
% MANUALISA  Aerospace Toolbox yoksa kullanilan basitlestirilmis
% 1976 US Standard Atmosphere yaklasimi (troposfer + alt stratosfer +
% 84852 m uzerinde ustel sonme).
    R  = 287.053;   % Ozgul gaz sabiti [J/(kg.K)]
    g0 = 9.80665;
    gamma = 1.4;

    h = min(h, 84852);   % ust sinirda tut

    if h <= 11000
        T0 = 288.15; P0 = 101325; L = -0.0065;
        T = T0 + L*h;
        P = P0 * (T/T0)^(-g0/(L*R));
    elseif h <= 20000
        T11 = 216.65; P11 = 22632.06;
        T = T11;
        P = P11 * exp(-g0*(h-11000)/(R*T11));
    elseif h <= 32000
        T20 = 216.65; P20 = 5474.89; L = 0.001;
        T = T20 + L*(h-20000);
        P = P20 * (T/T20)^(-g0/(L*R));
    elseif h <= 47000
        T32 = 228.65; P32 = 868.02; L = 0.0028;
        T = T32 + L*(h-32000);
        P = P32 * (T/T32)^(-g0/(L*R));
    else
        T47 = 270.65; P47 = 110.91;
        T = T47;
        P = P47 * exp(-g0*(h-47000)/(R*T47));
    end

    rho = P/(R*T);
    a_sound = sqrt(gamma*R*T);
end


function Cd = dragCoefficient(M, Cd0)
% DRAGCOEFFICIENT  Mach sayisina bagli dinamik surukleme katsayisi.
%   - M < 0.8            : Subsonik, referans Cd0 (~0.2)
%   - 0.8 <= M <= 1.2     : Transonik sok dalgasi sicramasi (Gaussian/
%                            sinuzoidal tepe, Cd_peak ~ 2.5*Cd0)
%   - M > 1.2             : Supersonik/hipersonik bolgede tepe degerinden
%                            hipersonik asimptotik degere (~0.9*Cd0)
%                            ustel sonme
%
%   Bu sekil, gercek roket ruzgar tuneli/ucus verilerinde (orn. Barrowman
%   yontemi ve amator roketcilikte kullanilan RASAero/OpenRocket Cd-Mach
%   egrilerinde) gozlemlenen tipik transonik direnc sicramasi davranisini
%   yansitir: sok dalgasinin M~1 civarinda olusturdugu ani basinc surukleme
%   artisi, ardindan supersonik hizlarda kademeli azalma.

    if nargin < 2 || isempty(Cd0)
        Cd0 = 0.2;
    end

    Cd_peak  = 2.5 * Cd0;    % Transonik pik deger (~0.50)
    Cd_hyper = 0.9 * Cd0;    % Hipersonik asimptotik deger (~0.18)

    if M < 0.8
        Cd = Cd0;
    elseif M <= 1.2
        x  = (M - 0.8) / 0.4;              % 0 -> 1 normalize
        Cd = Cd0 + (Cd_peak - Cd0) * sin(pi*x);
    else
        Cd = Cd_hyper + (Cd0 - Cd_hyper) * exp(-(M - 1.2)/2.0);
    end
end
