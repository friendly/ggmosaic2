# Gas pressure model for categorical data

In my paper, Conceptual and Visual Models for Categorical Data, I describe a physical model
for categorical frequency tables based on pressure & energy.

I'd like to implement mosaic-like displays to illustrate this, for use also in a
paper describing the physical model for least squares estimation, as shown in the
ggsprings package.

The basic ideas for frequency data are shown in Figs 2 - 5 in the paper.
The notes in `dev/expected-area-jitter.md` are a start on this for a static display.
This should be done first.

What I'd like to do is to take the iterative proportional fitting algorithm from `stats::loglin()`
and implement this as an animated display of the results from fitting the margins for each
term in a loglinear model, as specified for `MASS::loglm()`


