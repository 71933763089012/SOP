using Common;

internal class Program
{
    static void Main()
    {
        Console.WriteLine("----- Naive approach to solving the secret santa problem -----");
        int participants = (int)MyToolBox.GetNumber("Please enter the number of participants: ", (n) => n > 2);
        bool[,] information = new bool[participants, participants];
        (int alpha, int beta)? pos = MyToolBox.GetPos("Please enter any pairs where alpha did NOT draw beta, format \"alpha,beta\" (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < participants && beta < participants && alpha >= 0 && beta >= 0);
        while (pos != null)
        {
            information[pos.Value.alpha, pos.Value.beta] = true;
            pos = MyToolBox.GetPos("Please enter more pairs (Leave empty to break): ", (alpha, beta) => alpha != beta && alpha < participants && beta < participants && alpha >= 0 && beta >= 0 && !information[alpha, beta]);
        }

        Console.WriteLine(new Naive(participants, information));
    }

    public class Naive(int participants, bool[,] information) : ProbabilityDistribution(participants)
    {
        readonly bool[,] Information = information;

        protected override void Calculate()
        {
            bool[] alreadyTaken = new bool[Participants];
            Tree tree = new();
            int pointer = 1;

            for (int i = 1; i < Participants; i++)
            {
                tree.Options++;
                if (Information[0, i])
                    continue;

                alreadyTaken[i] = true;
                tree.Branches.Add(new(i));
                Recursive(alreadyTaken, tree.Branches[^1], pointer);
                alreadyTaken[i] = false;
            }

            Fraction Z = tree.Evaluate(Fractions);
            if (Z == 0)
                throw new InvalidOperationException("No assignment satisfies the supplied information.");

            for (int i = 0; i < Participants; i++)
                for (int j = 0; j < Participants; j++)
                    Fractions[i, j] /= Z;

            Check();
        }

        void Recursive(bool[] alreadyTaken, Branch branch, int pointer)
        {
            for (int i = 0; i < Participants; i++)
            {
                if (alreadyTaken[i] || i == pointer)
                    continue;

                branch.Options++;
                if (Information[pointer, i])
                    continue;

                alreadyTaken[i] = true;
                branch.Branches.Add(new(i));
                Recursive(alreadyTaken, branch.Branches[^1], pointer + 1);
                alreadyTaken[i] = false;
            }
            if (pointer == Participants - 1 && !alreadyTaken[pointer])
                branch.Options++;
        }
    }

    public class Tree()
    {
        public List<Branch> Branches = [];

        public int Options = 0;

        // Returns Z, probability of succes
        public Fraction Evaluate(Fraction[,] fractions)
        {
            Fraction total = Fraction.Zero();
            foreach (Branch branch in Branches)
                total += branch.Evaluate(0, Options, fractions);
            return total;
        }
    }

    public class Branch(int value)
    {
        public List<Branch> Branches = [];
        public readonly int Value = value;

        public int Options = 0;

        public Fraction Evaluate(int layer, long divisor, Fraction[,] fractions)
        {
            Fraction weight;
            if (Options == 0)
                weight = new Fraction(1, divisor);
            else
            {
                weight = Fraction.Zero();
                divisor *= Options;
                foreach (Branch branch in Branches)
                    weight += branch.Evaluate(layer + 1, divisor, fractions);
            }

            fractions[layer, Value] += weight;
            return weight;
        }
    }
}