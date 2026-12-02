# tmux et multiplexeur de terminaux

https://linuxfr.org/news/interminable-liste-de-terminaux

## introduction

tmux (et son cousin screen du project GNU) sont des multiplexeur de terminaux.
À partir d'un terminal existant, il est possible de créer autant de
sous-terminaux que désirés, permettant d'interagir avec plusieurs session au
sein de la même fenêtre du bureau graphique. Ce sont des composants essentiels
pour les interfaces textuelles, permettant par exemple d'afficher côte à côte
une fenêtre d'édition avec VI, un environnement d'excution bash, et un
environnement de test ou de monitoring.

## Gestion des panes dans tmux

Tmux, comme toute application textuelle, montre tout son intérêts lorsqu'on
associe les fonctions les plus utile à des raccourcis clavier, en particulier
pour diviser la fenêtre en cours en multiple sous écran appellés `panes` dans la
terminologie `tmux`


Par exemple

| prefix | action |
|--------|-----|
|  -      |	split-window -h (split horizontally)|
|  |      |	split-window -v (split vertically)|
|  {     |Move the current pane left|
|  {     |Move the current pane right|
| h,j,k,l |Switch to pane to the direction|
|  q |Show pane numbers|
|  0 … 9 |Switch/select pane by number|
|  z |Toggle pane zoom|
|  !  |Convert pane into a window|
| m ou M | convertis une fenêtre en pane |
| Ctrl + (↑ ↓) |Resize current pane height (after Prefix, hold down the Ctrl key while tapping the up or down key)|
| Ctrl + (← →) |Resize current pane width (after Prefix, hold down the Ctrl key while tapping the right or left key)|
| x | Close current pane|
| Spacebar |Toggle between pane layouts|
| o | Switch to next pane|
| z | zoom sur le panneaux en cours|


## multiple session

Les sessions peuvent servir à se reconnecter sur une session distante par ssh. À
la déconnection, la session n'est pas perdu, et vous pouvez vous reconnecter sur
une session existante en revenant sur cette machine, et retrouver immédiatement
les fenêtre et pane tmux existant. 

Sur un ordinateur local, avoir plusieurs sessions peut présenter plusieurs
bénéfices, par exemple si on doit travailler sur plusieurs projets. 
If you work on multiple projects, you can dedicate one tmux session to each project.
• Session A (Frontend): 3 windows containing your code editor, a running local server, and browser log listeners.
• Session B (Backend API): 2 windows containing Docker containers, database shells, and microservice configurations.
• Session C (Dotfiles/Config): A scratch workspace where you tweak your system configs or take notes.
By separating them into distinct sessions, you can jump between projects instantly using Prefix + s (which opens the session picker menu). Your workspace layout, command histories, and current working directories for each project remain completely untouched and clean.

On peut voir les sessions comme des bureaux virtuels sous Linux. Chaque bureau est concentré sur une tâche particulière, 
et changer de bureau permet de retrouver son set-up visuel immédiatement, sans devoir réorganiser toutes les fenêtres.

## gestion des panes par l'exemple


Command	Purpose	Sample Usage
split-window	Splits the active pane into two.	tmux split-window -h -c "#{pane_current_path}"
(Splits horizontally, keeping your current folder)

new-pane	Spawns a floating pane (tmux 3.7+).	tmux new-pane -x 80% -y 80% -T scratchpad
(Creates an 80% centered floating window)

join-pane	Moves a pane from one window/layout into another.	tmux join-pane -s :1.2 -t :2.1
(Moves pane 2 of window 1 into pane 1 of window 2)

break-pane	Detaches the active pane and turns it into a full window.	tmux break-pane -d
(Breaks the pane out into the background)

kill-pane	Force-closes a pane without confirmation.	tmux kill-pane -t :.1
(Instantly kills pane indices 1 of current window)

select-pane	Switches focus, targets specific panes, or alters layout state.	tmux select-pane -D
(Moves focus down)
tmux select-pane -M
(Toggles the active pane between tiled and floating)

resize-pane	Changes the height or width of a pane.	tmux resize-pane -R 5
(Expands the pane 5 cells to the right)

list-panes	Outputs structural information and metrics about open panes.	tmux list-panes -F "#{pane_id} #{pane_pid}"
(Lists IDs and process IDs)

swap-pane	Swaps the position of two panes.	tmux swap-pane -s :.1 -t :.2
(Swaps positions of pane 1 and pane 2)

capture-pane	Grabs text history out of a pane's buffer.	tmux capture-pane -S -100 -p
(Dumps the last 100 lines of terminal history to standard output)

## snippet

### avoir une ardoise (scratchpad) escamotable

```bash
# Toggle a persistent floating scratchpad pane using Alt + f
bind-key -n M-f run-shell ' \
    floating_id=$(tmux list-panes -F "#{{pane_title}} #{{pane_id}}" | grep "^scratchpad" | awk "{print \$2}"); \
    if [ -n "$floating_id" ]; then \
        if [ "$(tmux display-message -p "#{{pane_id}}")" = "$floating_id" ]; then \
            tmux join-pane -s "$floating_id" -t !; \
        else \
            tmux select-pane -t "$floating_id"; \
        fi; \
    else \
        tmux new-pane -x 80% -y 75% -X 10% -Y 12% -T scratchpad; \
    fi'
```
